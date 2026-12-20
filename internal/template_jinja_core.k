namespace template_jinja_core;

import std;

fn append_html_escaped(dst: u8[>..]&, s: const u8[:]) {
    for i in s.len {
        let b = s[i];
        if b == 60 { dst.append("&lt;"); }
        else if b == 62 { dst.append("&gt;"); }
        else if b == 38 { dst.append("&amp;"); }
        else if b == 34 { dst.append("&quot;"); }
        else { dst.push(b); }
    }
}
