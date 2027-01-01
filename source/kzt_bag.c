/* KZT Realistic Weapons: refill of Zombix and Adrenaline.
 * The inventory structures come from VISE (VISE::_ADD_CASH) by letilav0, MIT licence: see VISE-LICENSE.txt. */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include "kzt_bag.h"

#define LOCAL_INVENTORY 0x02EDE700u
#define FIRST_ROOT 0x70u
#define ROOTS 13
#define MAX_SEEN 20000
#define MAX_DEPTH 6

enum { DONE = 1, FULL = 2, NO_GAME = -1, NO_BAG = -2, NOT_FOUND = -3, MISMATCH = -4, NOT_WRITTEN = -5 };

typedef struct {
    uint64_t type;
    uint64_t children;
    uint16_t count;
    uint8_t pad[6];
    int64_t quantity;
    uint8_t guid[16];
    uint64_t parent;
    uint64_t info;
} node_t;
typedef char check_node[sizeof(node_t) == 0x40 && offsetof(node_t, quantity) == 0x18 && offsetof(node_t, info) == 0x38 ? 1 : -1];

typedef struct {
    uint32_t hash;
    uint64_t best;
    int64_t best_quantity, total;
    int packs, seen;
} search_t;

static const vise_host_api_v1 *g_host;
static vise_handle_t g_on;

static vise_str_view_t text(const char *s)
{
    vise_str_view_t v;
    v.data = s;
    v.len = (size_t)lstrlenA(s);
    return v;
}
static BOOL peek(uint64_t at, void *out, size_t n)
{
    SIZE_T got = 0;
    return at >= 0x10000u && at < 0x7FFFFFFFFFFFull && ReadProcessMemory(GetCurrentProcess(), (LPCVOID)(uintptr_t)at, out, n, &got) && got == n;
}
static void visit(search_t *s, uint64_t at, int depth)
{
    node_t node;
    uint32_t hash = 0;
    uint64_t list[64];
    int i, done;
    if (++s->seen > MAX_SEEN || !peek(at, &node, sizeof node))
        return;
    if (peek(node.info + 8, &hash, sizeof hash) && hash == s->hash && node.quantity > 0 && node.quantity <= 100) {
        s->total += node.quantity;
        ++s->packs;
        if (node.quantity > s->best_quantity) {
            s->best = at;
            s->best_quantity = node.quantity;
        }
    }
    if (depth >= MAX_DEPTH || node.count > 4096)
        return;
    for (done = 0; done < node.count; done += 64) {
        const int part = node.count - done < 64 ? node.count - done : 64;
        if (!peek(node.children + (uint64_t)done * 8, list, (size_t)part * 8))
            return;
        for (i = 0; i < part && s->seen <= MAX_SEEN; ++i)
            if (list[i])
                visit(s, list[i], depth + 1);
    }
}
static BOOL put(uint64_t node, int64_t before, int64_t after)
{
    const uint64_t at = node + offsetof(node_t, quantity);
    MEMORY_BASIC_INFORMATION page;
    if (at % 8 || !VirtualQuery((LPCVOID)(uintptr_t)at, &page, sizeof page) || page.State != MEM_COMMIT ||
        !(page.Protect & (PAGE_READWRITE | PAGE_EXECUTE_READWRITE | PAGE_WRITECOPY)) || (page.Protect & PAGE_GUARD))
        return FALSE;
    return InterlockedCompareExchange64((volatile LONG64 *)(uintptr_t)at, after, before) == before;
}
static int fill(uint32_t hash, int64_t most, int64_t have, search_t *s)
{
    static const uint8_t k_code[8] = {0x48, 0x8B, 0x05, 0x31, 0x87, 0xC7, 0x07, 0x48};
    vise_target_image_info_v1 image;
    uint8_t code[8];
    uint64_t inventory, roots[ROOTS];
    int i;
    memset(&image, 0, sizeof image);
    image.size = (uint32_t)sizeof image;
    if (!g_host->target_image || g_host->target_image(g_host->ctx, &image) != VISE_OK || !image.base_address ||
        image.image_size < 0x0B06D000u || !peek(image.base_address + LOCAL_INVENTORY, code, sizeof code) ||
        memcmp(code, k_code, sizeof code))
        return NO_GAME;
    inventory = ((uint64_t(*)(void))(uintptr_t)(image.base_address + LOCAL_INVENTORY))();
    if (!peek(inventory + FIRST_ROOT, roots, sizeof roots))
        return NO_BAG;
    s->hash = hash;
    for (i = 0; i < ROOTS; ++i)
        if (roots[i])
            visit(s, roots[i], 0);
    if (!s->packs)
        return NOT_FOUND;
    if (s->total != have)
        return MISMATCH;
    if (have >= most)
        return FULL;
    return put(s->best, s->best_quantity, s->best_quantity + most - have) ? DONE : NOT_WRITTEN;
}
static BOOL whole(vise_str_view_t json, const char *name, int64_t *out)
{
    const size_t length = (size_t)lstrlenA(name);
    size_t i, k;
    for (i = 0; json.data && i + length + 3 < json.len; ++i) {
        int64_t value = 0;
        BOOL any = FALSE;
        if (json.data[i] != '"' || json.data[i + length + 1] != '"')
            continue;
        for (k = 0; k < length && json.data[i + 1 + k] == name[k]; ++k) {
        }
        if (k < length)
            continue;
        for (i += length + 2; i < json.len && (json.data[i] == ' ' || json.data[i] == ':'); ++i) {
        }
        for (; i < json.len && json.data[i] >= '0' && json.data[i] <= '9' && value < 100000000000ll; ++i, any = TRUE)
            value = value * 10 + (json.data[i] - '0');
        *out = value;
        return any;
    }
    return FALSE;
}
static void VISE_CALL on_fill(void *user, vise_str_view_t name, vise_str_view_t json)
{
    int64_t hash = 0, most = 0, have = 0;
    search_t s;
    char line[128];
    int code = NO_GAME;
    (void)user;
    (void)name;
    memset(&s, 0, sizeof s);
    if (whole(json, "hash", &hash) && whole(json, "most", &most) && whole(json, "have", &have) && hash > 0 && hash <= 0xFFFFFFFFll &&
        have > 0 && most > 0 && most <= 20)
        code = fill((uint32_t)hash, most, have, &s);
    wsprintfA(line, "{\"code\":%d,\"found\":%d,\"packs\":%d,\"seen\":%d}", code, (int)s.total, s.packs, s.seen);
    g_host->emit_event(g_host->ctx, text("kzt.bag.result"), text(line), VISE_EVENT_EMIT_EXCLUDE_SELF);
}

void kzt_bag_start(const vise_host_api_v1 *host)
{
    g_host = host;
    (void)host->subscribe_event(host->ctx, text("kzt.bag.fill"), on_fill, NULL, &g_on);
}
void kzt_bag_stop(const vise_host_api_v1 *host)
{
    (void)host->unsubscribe_event(host->ctx, g_on);
}
