#include "clipboard.h"
#include <assert.h>

int main(void) {
    const char *url = "https://example.org/sub";
    assert(senko_clipboard_use_url(NULL, url));
    assert(senko_clipboard_use_url("Subscription", url));
    assert(!senko_clipboard_use_url("Subscription", NULL));
    assert(!senko_clipboard_use_url("vless://server", url));
    assert(!senko_clipboard_use_url("one\ntwo", url));
    assert(!senko_clipboard_use_url("[Interface]", url));
    assert(!senko_clipboard_use_url("{}", url));
    return 0;
}
