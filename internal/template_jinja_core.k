namespace template_jinja_core;

import std;

inline fn _k_find2(s: const u8[:], c0: u8, c1: u8) -> i64 {
    var i: i64 = 0;
    while i + 1 < s.len { if s[i] == c0 && s[i + 1] == c1 { return i; } i += 1; }
    return -1;
}
inline fn _k_sub(b: const u8[:], a: i64, c: i64) -> const u8[:] {
    let lo = if a < 0 { 0 } else if a > b.len { b.len } else { a };
    let hi = if c < lo { lo } else if c > b.len { b.len } else { c };
    return b[lo..hi];
}
inline fn append_html_escaped(dst: u8[>..]&, s: const u8[:]) {
    for i in s.len {
        let b = s[i];
        if b == 60 { dst.append("&lt;"); }
        else if b == 62 { dst.append("&gt;"); }
        else if b == 38 { dst.append("&amp;"); }
        else if b == 34 { dst.append("&quot;"); }
        else { dst.push(b); }
    }
}
