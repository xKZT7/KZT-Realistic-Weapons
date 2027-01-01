/* KZT Realistic Weapons, module 2.2.0: mouse and cursor of the menu.
 * The sound part is not published, because of the licence of the sounds. Without KZT_WITH_SOUND,
 * kzt_mouse.c and kzt_bag.c compile on their own. */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <psapi.h>

#include <stddef.h>
#include <vise.h>
#include "kzt_bag.h"

#ifdef KZT_WITH_SOUND
#include "kzt_sound.h"
#endif

#define HOLD_MS 600u
#define OWNER_MS 500
#define MAX_BLOCK 65536u
#define NEEDED_MINOR 3u
#define MAX_PLACES 8
#define MAX_MODULES 1024
#define MAX_TABS 8

typedef UINT(WINAPI *raw_data_fn)(HRAWINPUT, UINT, LPVOID, PUINT, UINT);
typedef UINT(WINAPI *raw_buffer_fn)(PRAWINPUT, PUINT, UINT);

static const vise_host_api_v1 *g_host;
static vise_handle_t g_read;
static volatile LONG64 g_until;
static volatile LONG g_x, g_y;
static volatile LONG g_seen;
static volatile LONG g_alive;
static void *volatile g_owner;
static volatile LONG64 g_owner_at;
static volatile LONG g_owner_rank;

typedef struct {
    double x, y;
    double left, top, right, bottom;
    double speed;
    double aspect;
    double rate;
    LONG64 moved_at;
    LONG color;
    LONG alpha;
    LONG pressed;
    LONG clicks;
    double click_x, click_y;
    BOOL wanted;
    BOOL placed;
    double row_x, row_y, row_w, row_h;
    double tab_y;
    double tab_x[MAX_TABS], tab_w[MAX_TABS];
    int rows, tabs, lock;
    LONG band;
} cursor_t;
static cursor_t g_cursor;
static SRWLOCK g_cursor_lock = SRWLOCK_INIT;
static HANDLE g_cursor_event, g_cursor_thread;
static volatile LONG g_cursor_ready;
static volatile LONG g_band_ready;
static volatile LONG g_cursor_stop;
static LONG64 g_ticks_per_second = 1;

typedef struct {
    void **slot;
    void *original;
    void *module;
    int rank;
} place_t;
static place_t g_data[MAX_PLACES], g_buffer[MAX_PLACES];

static vise_str_view_t text(const char *s)
{
    vise_str_view_t v;
    v.data = s;
    v.len = (size_t)lstrlenA(s);
    return v;
}

static void say(vise_log_level_t level, const char *s)
{
    if (g_host && g_host->log)
        g_host->log(g_host->ctx, level, text(s));
}

static BOOL menu_has_mouse(void)
{
    return (LONG64)GetTickCount64() < InterlockedCompareExchange64(&g_until, 0, 0);
}

static BOOL is_owner(void *who, int rank)
{
    const LONG64 now = (LONG64)GetTickCount64();
    void *const owner = InterlockedCompareExchangePointer(&g_owner, NULL, NULL);
    if (owner && owner != who && rank <= InterlockedCompareExchange(&g_owner_rank, 0, 0) && now - InterlockedCompareExchange64(&g_owner_at, 0, 0) < OWNER_MS)
        return FALSE;
    InterlockedExchangePointer(&g_owner, who);
    InterlockedExchange(&g_owner_rank, rank);
    InterlockedExchange64(&g_owner_at, now);
    return TRUE;
}

static double clamp(double value, double low, double high)
{
    return value < low ? low : value > high ? high : value;
}

static LONG64 precise_now(void)
{
    LARGE_INTEGER now;
    QueryPerformanceCounter(&now);
    return now.QuadPart;
}

static void move_cursor(LONG dx, LONG dy, USHORT buttons)
{
    BOOL changed = FALSE;
    AcquireSRWLockExclusive(&g_cursor_lock);
    if (g_cursor.wanted && g_cursor.placed) {
        if (dx || dy) {
            const LONG64 now = precise_now();
            const double pause = clamp((double)(now - g_cursor.moved_at) / (double)g_ticks_per_second, 0.0, 1.0);
            const double counts = (double)(dx < 0 ? -dx : dx) + (double)(dy < 0 ? -dy : dy);
            double gain;
            g_cursor.rate = clamp(g_cursor.rate / (1.0 + pause / 0.05 + pause * pause / 0.005) + counts / 0.05, 0.0, 600.0);
            g_cursor.moved_at = now;
            gain = (0.63 + clamp(g_cursor.rate * 0.00175, 0.0, 0.6)) * g_cursor.speed;
            g_cursor.x = clamp(g_cursor.x + dx * gain, g_cursor.left, g_cursor.right);
            g_cursor.y = clamp(g_cursor.y + dy * gain, g_cursor.top, g_cursor.bottom);
            changed = TRUE;
        }
        if (buttons & RI_MOUSE_LEFT_BUTTON_DOWN) {
            if (g_cursor.clicks++ == 0) {
                g_cursor.click_x = g_cursor.x;
                g_cursor.click_y = g_cursor.y;
            }
            g_cursor.pressed = 1;
            changed = TRUE;
        }
        if (buttons & RI_MOUSE_LEFT_BUTTON_UP) {
            g_cursor.pressed = 0;
            changed = TRUE;
        }
    }
    ReleaseSRWLockExclusive(&g_cursor_lock);
    if (changed && g_cursor_event)
        SetEvent(g_cursor_event);
}

static void take(RAWINPUT *raw, UINT bytes, const place_t *place)
{
    const UINT need = (UINT)(offsetof(RAWINPUT, data) + sizeof(RAWMOUSE));
    const BOOL absolute = (raw->data.mouse.usFlags & MOUSE_MOVE_ABSOLUTE) != 0;
    LONG dx, dy;
    USHORT buttons;
    if (bytes < need || raw->header.dwType != RIM_TYPEMOUSE || raw->header.dwSize < need)
        return;
    dx = absolute ? 0 : raw->data.mouse.lLastX;
    dy = absolute ? 0 : raw->data.mouse.lLastY;
    buttons = raw->data.mouse.usButtonFlags & (RI_MOUSE_LEFT_BUTTON_DOWN | RI_MOUSE_LEFT_BUTTON_UP);
    if (dx == 0 && dy == 0 && buttons == 0)
        return;
    if (dx || dy)
        InterlockedExchange(&g_alive, 1);
    if (!menu_has_mouse())
        return;
    if (is_owner(place->module, place->rank)) {
        InterlockedExchangeAdd(&g_x, dx);
        InterlockedExchangeAdd(&g_y, dy);
        if (dx || dy)
            InterlockedIncrement(&g_seen);
        move_cursor(dx, dy, buttons);
    }
    if (!absolute) {
        raw->data.mouse.lLastX = 0;
        raw->data.mouse.lLastY = 0;
    }
}

static UINT on_raw_data(LONG who, HRAWINPUT handle, UINT command, LPVOID data, PUINT size, UINT header)
{
    const UINT got = ((raw_data_fn)g_data[who].original)(handle, command, data, size, header);
    if (data && command == RID_INPUT && got != (UINT)-1 && got >= sizeof(RAWINPUTHEADER))
        take((RAWINPUT *)data, got, &g_data[who]);
    return got;
}

static UINT on_raw_buffer(LONG who, PRAWINPUT data, PUINT size, UINT header)
{
    const UINT room = size ? *size : 0;
    const UINT count = ((raw_buffer_fn)g_buffer[who].original)(data, size, header);
    UINT at = 0, i;
    if (!data || count == (UINT)-1 || count == 0)
        return count;
    for (i = 0; i < count; ++i) {
        RAWINPUT *raw = (RAWINPUT *)((BYTE *)data + at);
        UINT bytes;
        if (at > room || room - at < sizeof(RAWINPUTHEADER))
            break;
        bytes = raw->header.dwSize;
        if (bytes < sizeof(RAWINPUTHEADER) || bytes > MAX_BLOCK || bytes > room - at)
            break;
        take(raw, bytes, &g_buffer[who]);
        at += (bytes + 7u) & ~7u;
    }
    return count;
}

#define HOOKS(n)                                                                                    \
    static UINT WINAPI data_##n(HRAWINPUT a, UINT b, LPVOID c, PUINT d, UINT e)                     \
    {                                                                                               \
        return on_raw_data(n, a, b, c, d, e);                                                       \
    }                                                                                               \
    static UINT WINAPI buffer_##n(PRAWINPUT a, PUINT b, UINT c) { return on_raw_buffer(n, a, b, c); }
HOOKS(0) HOOKS(1) HOOKS(2) HOOKS(3) HOOKS(4) HOOKS(5) HOOKS(6) HOOKS(7)
static void *const k_data[MAX_PLACES] = { data_0, data_1, data_2, data_3, data_4, data_5, data_6, data_7 };
static void *const k_buffer[MAX_PLACES] = { buffer_0, buffer_1, buffer_2, buffer_3,
                                            buffer_4, buffer_5, buffer_6, buffer_7 };

static BOOL set_slot(void **slot, void *value)
{
    MEMORY_BASIC_INFORMATION page;
    DWORD old, ignored, wanted = PAGE_READWRITE;
    if (!VirtualQuery(slot, &page, sizeof(page)) || page.State != MEM_COMMIT)
        return FALSE;
    if (page.Protect & (PAGE_EXECUTE | PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY))
        wanted = PAGE_EXECUTE_READWRITE;
    if (!VirtualProtect(slot, sizeof(void *), wanted, &old))
        return FALSE;
    InterlockedExchangePointer(slot, value);
    VirtualProtect(slot, sizeof(void *), old, &ignored);
    return TRUE;
}

static BOOL is_ours(void *const *hooks, void *value)
{
    int i;
    for (i = 0; i < MAX_PLACES; ++i)
        if (hooks[i] == value)
            return TRUE;
    return FALSE;
}

static BOOL hook(place_t *places, void *const *hooks, void **slot, void *module, int rank)
{
    int i;
    if (!*slot || is_ours(hooks, *slot))
        return FALSE;
    for (i = 0; i < MAX_PLACES; ++i)
        if (places[i].slot == slot)
            return FALSE;
    for (i = 0; i < MAX_PLACES; ++i) {
        if (places[i].slot)
            continue;
        places[i].original = *slot;
        places[i].module = module;
        places[i].rank = rank;
        places[i].slot = slot;
        if (set_slot(slot, hooks[i]))
            return TRUE;
        places[i].slot = NULL;
        return FALSE;
    }
    return FALSE;
}

static BOOL hook_module(BYTE *base, int rank)
{
    const IMAGE_DOS_HEADER *dos = (const IMAGE_DOS_HEADER *)base;
    const IMAGE_NT_HEADERS *nt;
    const IMAGE_IMPORT_DESCRIPTOR *lib;
    DWORD image, start;
    BOOL done = FALSE;
    if (!base || dos->e_magic != IMAGE_DOS_SIGNATURE)
        return FALSE;
    nt = (const IMAGE_NT_HEADERS *)(base + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE)
        return FALSE;
    image = nt->OptionalHeader.SizeOfImage;
    start = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress;
    if (!start || start >= image)
        return FALSE;
    for (lib = (const IMAGE_IMPORT_DESCRIPTOR *)(base + start); lib->Name; ++lib) {
        const IMAGE_THUNK_DATA *name;
        IMAGE_THUNK_DATA *slot;
        if (lib->Name >= image || !lib->OriginalFirstThunk || lib->OriginalFirstThunk >= image ||
            !lib->FirstThunk || lib->FirstThunk >= image)
            continue;
        name = (const IMAGE_THUNK_DATA *)(base + lib->OriginalFirstThunk);
        slot = (IMAGE_THUNK_DATA *)(base + lib->FirstThunk);
        for (; name->u1.AddressOfData; ++name, ++slot) {
            const char *wanted;
            if (IMAGE_SNAP_BY_ORDINAL(name->u1.Ordinal) || name->u1.AddressOfData >= image)
                continue;
            wanted = (const char *)((IMAGE_IMPORT_BY_NAME *)(base + name->u1.AddressOfData))->Name;
            if (wanted[0] != 'G' || wanted[3] != 'R')
                continue;
            if (lstrcmpA(wanted, "GetRawInputData") == 0)
                done |= hook(g_data, k_data, (void **)&slot->u1.Function, base, rank);
            else if (lstrcmpA(wanted, "GetRawInputBuffer") == 0)
                done |= hook(g_buffer, k_buffer, (void **)&slot->u1.Function, base, rank);
        }
    }
    return done;
}

static BOOL is_native_engine(const WCHAR *leaf)
{
    static const WCHAR end[] = L"_native.dll";
    const int size = lstrlenW(leaf), tail = (int)(sizeof(end) / sizeof(end[0])) - 1;
    if (lstrcmpiW(leaf, L"hustler_game.dll") == 0)
        return TRUE;
    return size > tail && lstrcmpiW(leaf + size - tail, end) == 0;
}

static BOOL starts_with(const WCHAR *path, const WCHAR *start, int length)
{
    return CompareStringOrdinal(path, length, start, length, TRUE) == CSTR_EQUAL;
}

static BOOL belongs_to_runner(const WCHAR *path, const WCHAR *folder, int length)
{
    const WCHAR *inside = path + length, *leaf = path, *p;
    for (p = path; *p; ++p)
        if (*p == L'\\' || *p == L'/')
            leaf = p + 1;
    if (is_native_engine(leaf))
        return TRUE;
    if (lstrlenW(path) <= length || !starts_with(path, folder, length))
        return FALSE;
    if (lstrcmpiW(leaf, L"vise-mnk.asi") == 0)
        return TRUE;
    if (lstrlenW(inside) > 8 && starts_with(inside, L"plugins\\", 8))
        return FALSE;
    if (lstrlenW(inside) > 9 && starts_with(inside, L"packages\\", 9))
        return FALSE;
    return lstrcmpiW(leaf, L"vise_core.dll") != 0 && lstrcmpiW(leaf, L"xinput1_4.dll") != 0 &&
        lstrcmpiW(leaf, L"ViceHook.dll") != 0;
}

static int rank_of(const WCHAR *leaf, BOOL main_file)
{
    if (main_file || is_native_engine(leaf))
        return 2;
    return lstrcmpiW(leaf, L"vise-mnk.asi") == 0 || starts_with(leaf, L"SDL", 3) ? 1 : 0;
}

static void look_everywhere(void)
{
    static HMODULE modules[MAX_MODULES];
    static WCHAR folder[MAX_PATH * 2], path[MAX_PATH * 2];
    char line[160], leaf[64];
    HMODULE self = GetModuleHandleW(NULL);
    DWORD bytes = 0, count, i;
    int length = 0, k;
    if (!GetModuleFileNameW(NULL, folder, MAX_PATH * 2))
        return;
    for (k = 0; folder[k]; ++k)
        if (folder[k] == L'\\' || folder[k] == L'/')
            length = k + 1;
    if (!K32EnumProcessModules(GetCurrentProcess(), modules, sizeof(modules), &bytes))
        bytes = 0;
    count = bytes / sizeof(HMODULE);
    if (count > MAX_MODULES)
        count = MAX_MODULES;
    if (count == 0) {
        modules[0] = self;
        count = 1;
    }
    for (i = 0; i < count; ++i) {
        HMODULE held = NULL;
        const WCHAR *name;
        const DWORD size = GetModuleFileNameW(modules[i], path, MAX_PATH * 2);
        if (!size || size >= MAX_PATH * 2)
            continue;
        if (modules[i] != self && !belongs_to_runner(path, folder, length))
            continue;
        if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCWSTR)(void *)modules[i], &held))
            continue;
        name = path;
        for (k = 0; path[k]; ++k)
            if (path[k] == L'\\' || path[k] == L'/')
                name = path + k + 1;
        if (hook_module((BYTE *)held, rank_of(name, modules[i] == self))) {
            for (k = 0; k < 63 && name[k]; ++k)
                leaf[k] = name[k] < 128 ? (char)name[k] : '?';
            leaf[k] = 0;
            wsprintfA(line, "[KZT mouse] ready, mouse read by %s", leaf);
            say(VISE_LOG_INFO, line);
            continue;
        }
        FreeLibrary(held);
    }
}

static BOOL any_place(void)
{
    int i;
    for (i = 0; i < MAX_PLACES; ++i)
        if (g_data[i].slot || g_buffer[i].slot)
            return TRUE;
    return FALSE;
}

static const WCHAR k_class[] = L"KZT_menu_cursor";

typedef struct {
    HWND game;
    POINT origin;
    double scale;
    BOOL usable;
} view_t;

typedef struct {
    HWND best;
    LONG area;
} search_t;

static BOOL is_game_window(HWND window, LONG *area)
{
    DWORD process = 0;
    RECT inside;
    WCHAR name[32];
    if (!window || !IsWindowVisible(window) || IsIconic(window))
        return FALSE;
    GetWindowThreadProcessId(window, &process);
    if (process != GetCurrentProcessId() || !GetClientRect(window, &inside))
        return FALSE;
    if (GetWindowLongPtrW(window, GWL_EXSTYLE) & (WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW))
        return FALSE;
    if (GetClassNameW(window, name, 32) && lstrcmpW(name, k_class) == 0)
        return FALSE;
    *area = inside.right * inside.bottom;
    return inside.right >= 640 && inside.bottom >= 360;
}

static BOOL CALLBACK look_at_window(HWND window, LPARAM data)
{
    search_t *search = (search_t *)data;
    LONG area = 0;
    if (is_game_window(window, &area) && area > search->area) {
        search->area = area;
        search->best = window;
    }
    return TRUE;
}

static BOOL exclusive_fullscreen(void)
{
    typedef HRESULT(WINAPI * state_fn)(int *);
    static state_fn state;
    static BOOL asked;
    int now = 0;
    if (!asked) {
        HMODULE shell = LoadLibraryExW(L"shell32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
        if (shell)
            state = (state_fn)(void *)GetProcAddress(shell, "SHQueryUserNotificationState");
        asked = TRUE;
    }
    return state && SUCCEEDED(state(&now)) && now == 3;
}

static view_t find_view(double aspect)
{
    view_t view;
    search_t search = { NULL, 0 };
    RECT inside;
    LONG area = 0;
    double shape;
    ZeroMemory(&view, sizeof(view));
    view.game = GetForegroundWindow();
    if (!is_game_window(view.game, &area)) {
        EnumWindows(look_at_window, (LPARAM)&search);
        view.game = search.best;
    }
    if (!view.game || !GetClientRect(view.game, &inside) || inside.bottom <= 0)
        return view;
    if (!ClientToScreen(view.game, &view.origin))
        return view;
    view.scale = inside.bottom / 1080.0;
    shape = (double)inside.right / inside.bottom;
    view.usable = aspect > 0.0 && shape > aspect * 0.985 && shape < aspect * 1.015 && !exclusive_fullscreen();
    return view;
}

static double inside_disk(double distance, double radius)
{
    return clamp(radius - distance + 0.5, 0.0, 1.0);
}

static void paint_disk(BYTE *pixel, double cover, LONG color)
{
    const double keep = 1.0 - cover;
    pixel[0] = (BYTE)(pixel[0] * keep + (color & 255) * cover + 0.5);
    pixel[1] = (BYTE)(pixel[1] * keep + ((color >> 8) & 255) * cover + 0.5);
    pixel[2] = (BYTE)(pixel[2] * keep + ((color >> 16) & 255) * cover + 0.5);
    pixel[3] = (BYTE)(pixel[3] * keep + 255.0 * cover + 0.5);
}

static BOOL paint_cursor(HWND window, HDC memory, BYTE *pixels, int size, double scale, LONG color, LONG pressed,
                         LONG alpha, POINT at)
{
    const double middle = size / 2.0, dot = (pressed ? 5.0 : 6.5) * scale;
    SIZE extent;
    POINT zero = { 0, 0 };
    BLENDFUNCTION blend;
    int x, y;
    for (y = 0; y < size; ++y) {
        for (x = 0; x < size; ++x) {
            BYTE *pixel = pixels + (y * size + x) * 4;
            const double dx = x + 0.5 - middle, dy = y + 0.5 - middle;
            const double distance = __builtin_sqrt(dx * dx + dy * dy);
            pixel[0] = pixel[1] = pixel[2] = pixel[3] = 0;
            paint_disk(pixel, 0.35 * inside_disk(distance, 14.0 * scale), color);
            paint_disk(pixel, 0.9 * inside_disk(distance, dot + 2.0 * scale), 0x09070E);
            paint_disk(pixel, inside_disk(distance, dot), 0xFFFFFF);
        }
    }
    extent.cx = extent.cy = size;
    blend.BlendOp = AC_SRC_OVER;
    blend.BlendFlags = 0;
    blend.SourceConstantAlpha = (BYTE)alpha;
    blend.AlphaFormat = AC_SRC_ALPHA;
    return UpdateLayeredWindow(window, NULL, &at, &extent, memory, &zero, 0, &blend, ULW_ALPHA);
}

typedef struct {
    HWND window;
    HDC memory;
    HBITMAP bitmap;
    HGDIOBJ before;
    BYTE *pixels;
    int w, h;
    BOOL row, shown;
    LONG color, bar, alpha;
    POINT at;
} band_t;

static BOOL band_place(const cursor_t *c, double *x, double *y, double *w, double *h, BOOL *row)
{
    int i = 0;
    if (c->rows <= 0 || c->row_h <= 0.0)
        return FALSE;
    if (c->lock > 0)
        i = c->lock;
    else if (c->y >= c->row_y && c->y < c->row_y + c->rows * c->row_h)
        i = (int)((c->y - c->row_y) / c->row_h) + 1;
    if (i > 0) {
        *x = c->row_x;
        *y = c->row_y + (i - 1) * c->row_h;
        *w = c->row_w;
        *h = c->row_h;
        *row = TRUE;
        return TRUE;
    }
    if (c->y > c->tab_y - 24.0 && c->y < c->tab_y + 26.0)
        for (i = 0; i < c->tabs; ++i)
            if (c->x > c->tab_x[i] - 13.5 && c->x < c->tab_x[i] + c->tab_w[i] + 13.5) {
                *x = c->tab_x[i] - 11.0;
                *y = c->tab_y - 17.0;
                *w = c->tab_w[i] + 22.0;
                *h = 34.0;
                *row = FALSE;
                return TRUE;
            }
    return FALSE;
}

static void band_pixel(BYTE *pixel, LONG color, double light)
{
    const double b = (color & 255) * light, g = ((color >> 8) & 255) * light, r = ((color >> 16) & 255) * light;
    pixel[0] = (BYTE)(b + 0.5);
    pixel[1] = (BYTE)(g + 0.5);
    pixel[2] = (BYTE)(r + 0.5);
    pixel[3] = (BYTE)(255.0 * light * 0.45 + 0.5);
}

static BOOL band_show(band_t *b, const cursor_t *c, const view_t *view, HWND above)
{
    double x, y, w, h;
    BOOL row, fresh = FALSE;
    POINT at;
    int px, py, pw, ph;
    if (!band_place(c, &x, &y, &w, &h, &row)) {
        if (b->shown)
            ShowWindow(b->window, SW_HIDE);
        b->shown = FALSE;
        return TRUE;
    }
    at.x = view->origin.x + (LONG)(x * view->scale + 0.5);
    at.y = view->origin.y + (LONG)(y * view->scale + 0.5);
    pw = (int)((x + w) * view->scale + 0.5) - (int)(x * view->scale + 0.5);
    ph = (int)((y + h) * view->scale + 0.5) - (int)(y * view->scale + 0.5);
    if (pw < 1 || ph < 1 || pw > 8192 || ph > 2048)
        return TRUE;
    if (!b->pixels || pw != b->w || ph != b->h) {
        BITMAPINFO info;
        BYTE *pixels = NULL;
        HBITMAP made;
        ZeroMemory(&info, sizeof(info));
        info.bmiHeader.biSize = sizeof(info.bmiHeader);
        info.bmiHeader.biWidth = pw;
        info.bmiHeader.biHeight = -ph;
        info.bmiHeader.biPlanes = 1;
        info.bmiHeader.biBitCount = 32;
        info.bmiHeader.biCompression = BI_RGB;
        made = CreateDIBSection(b->memory, &info, DIB_RGB_COLORS, (void **)&pixels, NULL, 0);
        if (!made)
            return FALSE;
        if (b->bitmap) {
            SelectObject(b->memory, made);
            DeleteObject(b->bitmap);
        } else {
            b->before = SelectObject(b->memory, made);
        }
        b->bitmap = made;
        b->pixels = pixels;
        b->w = pw;
        b->h = ph;
        fresh = TRUE;
    }
    if (fresh || row != b->row || c->band != b->color || c->color != b->bar || c->alpha != b->alpha) {
        SIZE extent;
        POINT zero = { 0, 0 };
        BLENDFUNCTION blend;
        const int bar = row ? (int)(3.0 * view->scale + 0.5) : 0;
        for (px = 0; px < pw; ++px) {
            const double along = (px + 0.5) / pw;
            if (px < bar) {
                BYTE *pixel = b->pixels + px * 4;
                band_pixel(pixel, c->color, 1.0);
                pixel[3] = 255;
            } else if (row) {
                band_pixel(b->pixels + px * 4, c->band, 0.06 + 0.34 * (1.0 - along));
            } else {
                const double edge = clamp((0.5 - __builtin_fabs(along - 0.5)) * pw / (10.0 * view->scale), 0.0, 1.0);
                band_pixel(b->pixels + px * 4, c->band, 0.26 * edge);
            }
        }
        for (py = 1; py < ph; ++py)
            CopyMemory(b->pixels + (size_t)py * pw * 4, b->pixels, (size_t)pw * 4);
        b->row = row;
        b->color = c->band;
        b->bar = c->color;
        b->alpha = c->alpha;
        b->at = at;
        extent.cx = pw;
        extent.cy = ph;
        blend.BlendOp = AC_SRC_OVER;
        blend.BlendFlags = 0;
        blend.SourceConstantAlpha = (BYTE)c->alpha;
        blend.AlphaFormat = AC_SRC_ALPHA;
        if (!UpdateLayeredWindow(b->window, NULL, &at, &extent, b->memory, &zero, 0, &blend, ULW_ALPHA))
            return FALSE;
    } else if (at.x != b->at.x || at.y != b->at.y) {
        b->at = at;
        SetWindowPos(b->window, NULL, at.x, at.y, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOSENDCHANGING);
    }
    if (!b->shown) {
        SetWindowPos(b->window, above, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW | SWP_NOSENDCHANGING);
        b->shown = TRUE;
    }
    return TRUE;
}

static DWORD WINAPI cursor_loop(void *unused)
{
    typedef void *(WINAPI * dpi_fn)(void *);
    dpi_fn exact_pixels = (dpi_fn)(void *)GetProcAddress(GetModuleHandleW(L"user32.dll"), "SetThreadDpiAwarenessContext");
    WNDCLASSW kind;
    HMODULE self = NULL;
    HWND window;
    HDC memory;
    HBITMAP bitmap = NULL;
    HGDIOBJ before = NULL;
    BYTE *pixels = NULL;
    view_t view;
    LONG64 looked = 0;
    LONG color = -1, pressed = -1, alpha = -1;
    POINT last = { 0, 0 };
    BOOL shown = FALSE, told = FALSE;
    band_t band;
    int size = 0;
    double scale = 0.0;
    (void)unused;
    if (exact_pixels)
        exact_pixels((void *)(LONG_PTR)-4);
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT | GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS,
                       (LPCWSTR)(void *)&cursor_loop, &self);
    ZeroMemory(&kind, sizeof(kind));
    kind.lpfnWndProc = DefWindowProcW;
    kind.hInstance = self;
    kind.lpszClassName = k_class;
    RegisterClassW(&kind);
    window = CreateWindowExW(WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW,
                             k_class, L"", WS_POPUP, 0, 0, 1, 1, NULL, NULL, self, NULL);
    memory = CreateCompatibleDC(NULL);
    ZeroMemory(&view, sizeof(view));
    ZeroMemory(&band, sizeof(band));
    band.window = CreateWindowExW(WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW,
                                  k_class, L"KZT band", WS_POPUP, 0, 0, 1, 1, NULL, NULL, self, NULL);
    band.memory = CreateCompatibleDC(NULL);
    InterlockedExchange(&g_band_ready, band.window && band.memory);
    if (!window || !memory) {
        say(VISE_LOG_WARN, "[KZT mouse] direct cursor unavailable, the game draws it");
        InterlockedExchange(&g_band_ready, 0);
        if (window)
            DestroyWindow(window);
        if (memory)
            DeleteDC(memory);
        if (band.window)
            DestroyWindow(band.window);
        if (band.memory)
            DeleteDC(band.memory);
        return 0;
    }
    while (!InterlockedCompareExchange(&g_cursor_stop, 0, 0)) {
        const LONG64 now = (LONG64)GetTickCount64();
        cursor_t c;
        BOOL visible;
        MSG message;
        while (PeekMessageW(&message, NULL, 0, 0, PM_REMOVE))
            DispatchMessageW(&message);
        AcquireSRWLockShared(&g_cursor_lock);
        c = g_cursor;
        ReleaseSRWLockShared(&g_cursor_lock);
        if (c.wanted && menu_has_mouse()) {
            if (now - looked > 250) {
                view = find_view(c.aspect);
                looked = now;
                InterlockedExchange(&g_cursor_ready, view.usable);
                if (!told) {
                    char line[128];
                    told = TRUE;
                    wsprintfA(line, "[KZT mouse] direct cursor %s (scale %d%%)", view.usable ? "on" : "not possible here",
                              (int)(view.scale * 100.0));
                    say(VISE_LOG_INFO, line);
                }
            }
            visible = view.usable && c.placed && c.alpha > 0 && GetForegroundWindow() == view.game;
        } else {
            visible = FALSE;
        }
        if (visible) {
            POINT at;
            if (view.scale != scale || !pixels) {
                BITMAPINFO info;
                HBITMAP made;
                scale = view.scale;
                size = (int)(30.0 * scale) + 2;
                ZeroMemory(&info, sizeof(info));
                info.bmiHeader.biSize = sizeof(info.bmiHeader);
                info.bmiHeader.biWidth = size;
                info.bmiHeader.biHeight = -size;
                info.bmiHeader.biPlanes = 1;
                info.bmiHeader.biBitCount = 32;
                info.bmiHeader.biCompression = BI_RGB;
                made = CreateDIBSection(memory, &info, DIB_RGB_COLORS, (void **)&pixels, NULL, 0);
                if (!made) {
                    pixels = NULL;
                    InterlockedExchange(&g_cursor_ready, 0);
                    break;
                }
                if (bitmap) {
                    SelectObject(memory, made);
                    DeleteObject(bitmap);
                } else {
                    before = SelectObject(memory, made);
                }
                bitmap = made;
                color = -1;
            }
            at.x = view.origin.x + (LONG)(c.x * scale) - size / 2;
            at.y = view.origin.y + (LONG)(c.y * scale) - size / 2;
            if (c.color != color || c.pressed != pressed || c.alpha != alpha) {
                color = c.color;
                pressed = c.pressed;
                alpha = c.alpha;
                last = at;
                paint_cursor(window, memory, pixels, size, scale, color, pressed, alpha, at);
            } else if (at.x != last.x || at.y != last.y) {
                last = at;
                SetWindowPos(window, NULL, at.x, at.y, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOSENDCHANGING);
            }
            if (!shown) {
                SetWindowPos(window, HWND_TOPMOST, 0, 0, 0, 0,
                             SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW | SWP_NOSENDCHANGING);
                shown = TRUE;
            }
            if (InterlockedCompareExchange(&g_band_ready, 0, 0) && !band_show(&band, &c, &view, window)) {
                InterlockedExchange(&g_band_ready, 0);
                ShowWindow(band.window, SW_HIDE);
                band.shown = FALSE;
            }
        } else if (shown) {
            ShowWindow(window, SW_HIDE);
            if (band.shown)
                ShowWindow(band.window, SW_HIDE);
            shown = band.shown = FALSE;
            looked = 0;
        }
        MsgWaitForMultipleObjectsEx(1, &g_cursor_event, shown ? 50 : c.wanted ? 100 : INFINITE, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
    }
    InterlockedExchange(&g_cursor_ready, 0);
    InterlockedExchange(&g_band_ready, 0);
    if (band.window)
        DestroyWindow(band.window);
    if (band.before)
        SelectObject(band.memory, band.before);
    if (band.bitmap)
        DeleteObject(band.bitmap);
    if (band.memory)
        DeleteDC(band.memory);
    DestroyWindow(window);
    if (before)
        SelectObject(memory, before);
    if (bitmap)
        DeleteObject(bitmap);
    DeleteDC(memory);
    UnregisterClassW(k_class, self);
    return 0;
}

static BOOL number(vise_str_view_t json, const char *name, double *out)
{
    const size_t length = (size_t)lstrlenA(name);
    size_t i, k;
    for (i = 0; json.data && i + length + 3 < json.len; ++i) {
        double value = 0.0, step = 1.0, sign = 1.0;
        int power = 0;
        BOOL any = FALSE;
        if (json.data[i] != '"' || json.data[i + length + 1] != '"')
            continue;
        for (k = 0; k < length && json.data[i + 1 + k] == name[k]; ++k) {
        }
        if (k < length)
            continue;
        i += length + 2;
        while (i < json.len && (json.data[i] == ' ' || json.data[i] == ':'))
            ++i;
        if (i < json.len && json.data[i] == 't') {
            *out = 1.0;
            return TRUE;
        }
        if (i < json.len && json.data[i] == '-') {
            sign = -1.0;
            ++i;
        }
        for (; i < json.len && json.data[i] >= '0' && json.data[i] <= '9'; ++i, any = TRUE)
            value = value * 10.0 + (json.data[i] - '0');
        if (i < json.len && json.data[i] == '.')
            for (++i; i < json.len && json.data[i] >= '0' && json.data[i] <= '9'; ++i, any = TRUE) {
                step /= 10.0;
                value += (json.data[i] - '0') * step;
            }
        if (any && i + 1 < json.len && (json.data[i] == 'e' || json.data[i] == 'E')) {
            const BOOL minus = json.data[++i] == '-';
            if (json.data[i] == '-' || json.data[i] == '+')
                ++i;
            for (; i < json.len && json.data[i] >= '0' && json.data[i] <= '9' && power < 30; ++i)
                power = power * 10 + (json.data[i] - '0');
            for (; power > 0; --power)
                value = minus ? value / 10.0 : value * 10.0;
        }
        if (any)
            *out = sign * value;
        return any;
    }
    return FALSE;
}

static BOOL follow_script(vise_str_view_t payload)
{
    double wanted = 0.0, value;
    BOOL ready;
    number(payload, "cursor", &wanted);
    if (wanted != 0.0 && !g_cursor_thread) {
        g_cursor_event = CreateEventW(NULL, FALSE, FALSE, NULL);
        if (g_cursor_event)
            g_cursor_thread = CreateThread(NULL, 0, cursor_loop, NULL, 0, NULL);
    }
    ready = wanted != 0.0 && g_cursor_thread && InterlockedCompareExchange(&g_cursor_ready, 0, 0) &&
        InterlockedCompareExchange(&g_alive, 0, 0);
    AcquireSRWLockExclusive(&g_cursor_lock);
    g_cursor.wanted = wanted != 0.0;
    if (g_cursor.wanted) {
        number(payload, "left", &g_cursor.left);
        number(payload, "top", &g_cursor.top);
        number(payload, "right", &g_cursor.right);
        number(payload, "bottom", &g_cursor.bottom);
        number(payload, "speed", &g_cursor.speed);
        number(payload, "aspect", &g_cursor.aspect);
        if (number(payload, "color", &value))
            g_cursor.color = (LONG)value & 0xFFFFFF;
        if (number(payload, "alpha", &value))
            g_cursor.alpha = (LONG)clamp(value, 0.0, 255.0);
        g_cursor.rows = number(payload, "rows", &value) ? (int)clamp(value, 0.0, 40.0) : 0;
        if (g_cursor.rows > 0) {
            int i;
            number(payload, "rowX", &g_cursor.row_x);
            number(payload, "rowY", &g_cursor.row_y);
            number(payload, "rowW", &g_cursor.row_w);
            number(payload, "rowH", &g_cursor.row_h);
            g_cursor.lock = number(payload, "lock", &value) ? (int)clamp(value, 0.0, g_cursor.rows) : 0;
            if (number(payload, "band", &value))
                g_cursor.band = (LONG)value & 0xFFFFFF;
            number(payload, "tabY", &g_cursor.tab_y);
            g_cursor.tabs = number(payload, "tabs", &value) ? (int)clamp(value, 0.0, MAX_TABS) : 0;
            for (i = 0; i < g_cursor.tabs; ++i) {
                char name[3] = { 't', (char)('1' + i), 0 };
                number(payload, name, &g_cursor.tab_x[i]);
                name[0] = 'w';
                number(payload, name, &g_cursor.tab_w[i]);
            }
        }
        if (!ready || !g_cursor.placed || (number(payload, "move", &value) && value != 0.0)) {
            number(payload, "x", &g_cursor.x);
            number(payload, "y", &g_cursor.y);
            g_cursor.clicks = 0;
        }
        g_cursor.x = clamp(g_cursor.x, g_cursor.left, g_cursor.right);
        g_cursor.y = clamp(g_cursor.y, g_cursor.top, g_cursor.bottom);
    }
    g_cursor.placed = ready;
    ReleaseSRWLockExclusive(&g_cursor_lock);
    if (g_cursor_event)
        SetEvent(g_cursor_event);
    return ready;
}

static void VISE_CALL on_read(void *user, vise_str_view_t name, vise_str_view_t payload)
{
    char line[256];
    double open = 0.0;
    LONG x, y;
    (void)user;
    (void)name;
    number(payload, "open", &open);
    if (open == 0.0) {
        LONG seen = InterlockedExchange(&g_seen, 0);
        InterlockedExchange64(&g_until, 0);
        InterlockedExchange(&g_x, 0);
        InterlockedExchange(&g_y, 0);
        AcquireSRWLockExclusive(&g_cursor_lock);
        g_cursor.wanted = g_cursor.placed = FALSE;
        g_cursor.pressed = g_cursor.clicks = 0;
        ReleaseSRWLockExclusive(&g_cursor_lock);
        if (g_cursor_event)
            SetEvent(g_cursor_event);
        if (seen > 0) {
            wsprintfA(line, "[KZT mouse] menu used %ld mouse moves", seen);
            say(VISE_LOG_INFO, line);
        }
        return;
    }
    if (!menu_has_mouse()) {
        if (!InterlockedCompareExchange(&g_alive, 0, 0))
            look_everywhere();
        InterlockedExchange(&g_x, 0);
        InterlockedExchange(&g_y, 0);
        AcquireSRWLockExclusive(&g_cursor_lock);
        g_cursor.placed = FALSE;
        g_cursor.pressed = g_cursor.clicks = 0;
        ReleaseSRWLockExclusive(&g_cursor_lock);
    }
    InterlockedExchange64(&g_until, (LONG64)GetTickCount64() + HOLD_MS);
    if (!InterlockedCompareExchange(&g_alive, 0, 0)) {
        follow_script(payload);
        return;
    }
    x = InterlockedExchange(&g_x, 0);
    y = InterlockedExchange(&g_y, 0);
    if (follow_script(payload)) {
        cursor_t c;
        AcquireSRWLockExclusive(&g_cursor_lock);
        c = g_cursor;
        g_cursor.clicks = 0;
        ReleaseSRWLockExclusive(&g_cursor_lock);
        wsprintfA(line, "{\"x\":%ld,\"y\":%ld,\"px\":%ld,\"py\":%ld,\"clicks\":%ld,\"cx\":%ld,\"cy\":%ld,\"held\":%ld,\"band\":%d}", x, y,
                  (LONG)(c.x * 100.0), (LONG)(c.y * 100.0), c.clicks, (LONG)(c.click_x * 100.0), (LONG)(c.click_y * 100.0),
                  c.pressed, c.rows > 0 && InterlockedCompareExchange(&g_band_ready, 0, 0) ? 1 : 0);
    } else {
        wsprintfA(line, "{\"x\":%ld,\"y\":%ld}", x, y);
    }
    g_host->emit_event(g_host->ctx, text("kzt.mouse.move"), text(line), VISE_EVENT_EMIT_EXCLUDE_SELF);
}

VISE_PLUGIN_ENTRY(const vise_host_api_v1 *host, vise_plugin_info_v1 *info)
{
    HMODULE self;
    if (!host || !info || host->abi_major != VISE_ABI_MAJOR || host->abi_minor < NEEDED_MINOR ||
        host->size < offsetof(vise_host_api_v1, emit_event) + sizeof(host->emit_event))
        return VISE_ERR_ABI_MISMATCH;
    if (g_host)
        return VISE_ERR_ALREADY_REGISTERED;
    info->size = (uint32_t)sizeof(*info);
    info->abi_major = VISE_ABI_MAJOR;
    info->abi_minor = NEEDED_MINOR;
    info->name = text("KZT module");
    info->version = text("2.2.0");
    info->author = text("KZT");

    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_PIN | GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS,
                            (LPCWSTR)(void *)&on_raw_data, &self))
        return VISE_ERR_UNAVAILABLE;
    g_host = host;
    kzt_bag_start(host);
#ifdef KZT_WITH_SOUND
    kzt_sound_start(host, self);
#endif
    if (host->subscribe_event(host->ctx, text("kzt.mouse.read"), on_read, NULL, &g_read) != VISE_OK) {
        say(VISE_LOG_WARN, "[KZT mouse] no messages with scripts, nothing changed");
        return VISE_OK;
    }
    {
        LARGE_INTEGER per_second;
        if (QueryPerformanceFrequency(&per_second) && per_second.QuadPart > 0)
            g_ticks_per_second = per_second.QuadPart;
    }
    look_everywhere();
    if (!any_place())
        say(VISE_LOG_INFO, "[KZT mouse] mouse reading not found yet, will look again when the menu opens");
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *host)
{
    int i;
    if (g_host != host)
        return;
    InterlockedExchange64(&g_until, 0);
    if (g_cursor_thread) {
        InterlockedExchange(&g_cursor_stop, 1);
        SetEvent(g_cursor_event);
        WaitForSingleObject(g_cursor_thread, 500);
        CloseHandle(g_cursor_thread);
        g_cursor_thread = NULL;
    }
    for (i = 0; i < MAX_PLACES; ++i) {
        if (g_data[i].slot && *g_data[i].slot == k_data[i] && set_slot(g_data[i].slot, g_data[i].original))
            g_data[i].slot = NULL;
        if (g_buffer[i].slot && *g_buffer[i].slot == k_buffer[i] && set_slot(g_buffer[i].slot, g_buffer[i].original))
            g_buffer[i].slot = NULL;
    }
    host->unsubscribe_event(host->ctx, g_read);
    kzt_bag_stop(host);
#ifdef KZT_WITH_SOUND
    kzt_sound_stop(host);
#endif
    g_host = NULL;
}
