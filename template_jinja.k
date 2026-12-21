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

inline fn clear_context(ctx: Context&) {
    ctx.count = 0;
}

inline fn set_var(ctx: Context&, k: const u8[:], v: const u8[:]) -> bool {
    if k.len == 0 || k.len > 31 || v.len > 63 {
        return false;
    }
    for i in ctx.count {
        if ctx.vars[(i) & 15].key[..] == k {
            ctx.vars[(i) & 15].val = v;
            return true;
        }
    }
    if ctx.count >= 16 {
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

inline fn has_var(ctx: Context&, k: const u8[:]) -> bool {
    let _, found = lookup_var(ctx, k);
    return found;
}

inline fn find_pair(s: const u8[:], from: i64, a: u8, b: u8) -> i64 {
    var i = from;
    let n = s.len - 1;
    while i < n {
        if s[i] == a && s[i + 1] == b { return i - from; }
        i += 1;
    }
    return -1;
}

inline fn append_slice_lim(buf: u8[..255]&, s: const u8[:], max_out: i64) -> bool {
    let lim = if max_out < 255 { max_out } else { 255 };
    if buf.len + s.len > lim { return false; }
    for i in s.len { buf.push(s[i]); }
    return true;
}

inline fn append_filtered(buf: u8[..255]&, val: const u8[:], flt: const u8[:], max_out: i64) -> bool {
    let lim = if max_out < 255 { max_out } else { 255 };
    let v = if flt == "trim" { trim(val) } else { val };
    let raw = flt == "safe";
    let up = flt == "upper";
    let lo = flt == "lower";
    for i in v.len {
        var c = v[i];
        if up && c >= 97 && c <= 122 { c -= 32; }
        else if lo && c >= 65 && c <= 90 { c += 32; }
        if !raw {
            if c == '&' { if !append_slice_lim(buf, "&amp;", lim) { return false; } continue; }
            if c == '<' { if !append_slice_lim(buf, "&lt;", lim) { return false; } continue; }
            if c == '>' { if !append_slice_lim(buf, "&gt;", lim) { return false; } continue; }
            if c == 34  { if !append_slice_lim(buf, "&quot;", lim) { return false; } continue; }
        }
        if buf.len >= lim { return false; }
        buf.push(c);
    }
    return true;
}

fn validate_template(tpl: const u8[:]) -> i64 {
    var p: i64 = 0;
    var in_if = false;
    var seen_else = false;
    while p < tpl.len {
        if p + 1 < tpl.len && tpl[p] == '{' {
            let nxt = tpl[p + 1];
            if nxt == '{' {
                let rel = find_pair(tpl, p + 2, 125, 125);
                if rel < 0 { return 1; }
                p = p + 4 + rel;
                continue;
            }
            if nxt == '#' {
                let rel = find_pair(tpl, p + 2, 35, 125);
                if rel < 0 { return 1; }
                p = p + 4 + rel;
                continue;
            }
            if nxt == '%' {
                let rel = find_pair(tpl, p + 2, 37, 125);
                if rel < 0 { return 1; }
                let stmt = trim(tpl[p + 2..p + 2 + rel]);
                p = p + 4 + rel;
                if starts_with(stmt, "if ") {
                    if in_if { return 4; }
                    in_if = true;
                    seen_else = false;
                } else if stmt == "else" {
                    if !in_if || seen_else { return 4; }
                    seen_else = true;
                } else if stmt == "endif" {
                    if !in_if { return 4; }
                    in_if = false;
                    seen_else = false;
                } else {
                    return 4;
                }
                continue;
            }
        }
        p += 1;
    }
    if in_if { return 4; }
    return 0;
}

fn evaluate_block(tpl: const u8[:], ctx: Context&, strict: bool, max_out: i64, out: RenderResult&) -> i64 {
    out.output = "";
    out.steps = 0;
    var buf:   u8[..255] = "";
    var steps: i64       = 0;
    var p:     i64       = 0;
    var active = true;
    var in_if = false;
    var seen_else = false;
    let lim = if max_out < 255 { max_out } else { 255 };

    while p < tpl.len {
        steps += 1;
        if steps > 128 {
            return 3;
        }
        if p + 1 < tpl.len && tpl[p] == '{' {
            let nxt = tpl[p + 1];
            if nxt == '{' {
                let rel = find_pair(tpl, p + 2, 125, 125);
                if rel < 0 { return 1; }
                let expr = trim(tpl[p + 2..p + 2 + rel]);
                p = p + 4 + rel;
                if !active { continue; }
                let lhs, rhs, has_flt = split_once(expr, "|");
                let name = if has_flt { trim(lhs) } else { expr };
                let flt = if has_flt { trim(rhs) } else { "" };
                let val, found = lookup_var(ctx, name);
                if !found && strict { return 2; }
                if !append_filtered(buf, val, flt, lim) { return 3; }
                continue;
            }
            if nxt == '#' {
                let rel = find_pair(tpl, p + 2, 35, 125);
                if rel < 0 { return 1; }
                p = p + 4 + rel;
                continue;
            }
            if nxt == '%' {
                let rel = find_pair(tpl, p + 2, 37, 125);
                if rel < 0 { return 1; }
                let stmt = trim(tpl[p + 2..p + 2 + rel]);
                p = p + 4 + rel;
                if starts_with(stmt, "if ") {
                    if in_if { return 4; }
                    let cond_var = trim(stmt[3..]);
                    let val, found = lookup_var(ctx, cond_var);
                    in_if = true;
                    seen_else = false;
                    active = found && val.len > 0 && val != "false" && val != "0";
                } else if stmt == "else" {
                    if !in_if || seen_else { return 4; }
                    seen_else = true;
                    active = !active;
                } else if stmt == "endif" {
                    if !in_if { return 4; }
                    in_if = false;
                    seen_else = false;
                    active = true;
                } else {
                    return 4;
                }
                continue;
            }
        }
        if active {
            if buf.len >= lim { return 3; }
            buf.push(tpl[p]);
        }
        p += 1;
    }
    if in_if { return 4; }
    out.output = buf[..];
    out.steps = steps;
    return 0;
}
