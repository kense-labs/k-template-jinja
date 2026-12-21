namespace template_jinja;

import std;
import .internal.template_jinja_core;

struct VarEntry {
    key: u8[..31] = "",
    val: u8[..63] = "",
}

struct Context {
    vars:  VarEntry[16] = [VarEntry { .. }; 16],
    count: i64          = 0,
}

struct RenderResult {
    output: u8[..255] = "",
    steps:  i64       = 0,
}

inline fn jinja_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "unclosed_tag"; }
    if rc == 2 { return "undefined_variable"; }
    if rc == 3 { return "budget_exceeded"; }
    return "unbalanced_if_block";
}

inline fn set_var(ctx: Context&, k: const u8[:], v: const u8[:]) -> bool {
    if ctx.count >= 16 || k.len == 0 || k.len > 31 || v.len > 63 {
        return false;
    }
    ctx.vars[(ctx.count) & 15] = VarEntry { key: k, val: v };
    ctx.count += 1;
    return true;
}

inline fn lookup_var(ctx: Context&, k: const u8[:]) -> const u8[:], bool {
    for i in ctx.count {
        if ctx.vars[(i) & 15].key[..] == k {
            return ctx.vars[(i) & 15].val[..], true;
        }
    }
    return "", false;
}

fn evaluate_block(tpl: const u8[:], ctx: Context&, strict: bool, max_out: i64, out: RenderResult&) -> i64 {
    out = RenderResult { .. };
    var buf:   u8[>..] = [];
    var steps: i64     = 0;
    var p:     i64     = 0;
    var active = true;
    var in_if = false;

    while p < tpl.len {
        steps += 1;
        if steps > 128 {
            return 3;
        }
        if starts_with(template_jinja_core::_k_sub(tpl[..], p, tpl.len), "{{") {
            let rel = template_jinja_core::_k_find2(template_jinja_core::_k_sub(tpl[..], p + 2, tpl.len), 125, 125);
            if rel < 0 {
                return 1;
            }
            let name = trim(template_jinja_core::_k_sub(tpl[..], p + 2, p + 2 + rel));
            p = p + 4 + rel;
            if !active {
                continue;
            }
            let val, found = lookup_var(ctx, name);
            if !found && strict {
                return 2;
            }
            template_jinja_core::append_html_escaped(buf, val);
            if buf.len > max_out || buf.len > 255 {
                return 3;
            }
        } else if starts_with(template_jinja_core::_k_sub(tpl[..], p, tpl.len), "{%") {
            let rel = template_jinja_core::_k_find2(template_jinja_core::_k_sub(tpl[..], p + 2, tpl.len), 37, 125);
            if rel < 0 {
                return 1;
            }
            let stmt = trim(template_jinja_core::_k_sub(tpl[..], p + 2, p + 2 + rel));
            p = p + 4 + rel;
            if starts_with(stmt, "if ") {
                if in_if {
                    return 4;
                }
                let cond_var = trim(stmt[3..]);
                let val, found = lookup_var(ctx, cond_var);
                in_if = true;
                active = found && val.len > 0 && val != "false" && val != "0";
            } else if stmt == "endif" {
                if !in_if {
                    return 4;
                }
                in_if = false;
                active = true;
            } else {
                return 4;
            }
        } else {
            if active {
                buf.push(tpl[p]);
                if buf.len > max_out || buf.len > 255 {
                    return 3;
                }
            }
            p += 1;
        }
    }
    if in_if {
        return 4;
    }
    out = RenderResult { output: buf[..], steps: steps };
    return 0;
}
