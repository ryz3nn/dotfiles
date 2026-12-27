#!/bin/sh
# Custom Antigravity CLI status line: model name + context usage (tokens & %).
# Zero external dependencies (POSIX sh + awk).

exec awk '
function skip_ws() {
  while (pos <= len) {
    c = substr(src, pos, 1)
    if (c == " " || c == "\t" || c == "\r" || c == "\n") {
      pos++
    } else {
      break
    }
  }
}

function parse_string(    out, c, esc) {
  if (substr(src, pos, 1) != "\"") return ""
  pos++
  out = ""
  while (pos <= len) {
    c = substr(src, pos, 1)
    pos++
    if (c == "\"") {
      return out
    }
    if (c == "\\") {
      if (pos > len) break
      esc = substr(src, pos, 1)
      pos++
      if (esc == "\"" || esc == "\\" || esc == "/") out = out esc
      else if (esc == "b") out = out "\b"
      else if (esc == "f") out = out "\f"
      else if (esc == "n") out = out "\n"
      else if (esc == "r") out = out "\r"
      else if (esc == "t") out = out "\t"
      else if (esc == "u") pos += 4
      else out = out esc
    } else {
      out = out c
    }
  }
  return out
}

function parse_value(path, depth,    c, key, child, sep, idx, start, val) {
  if (depth > 32 || pos > len) return
  skip_ws()
  if (pos > len) return
  c = substr(src, pos, 1)

  if (c == "{") {
    pos++
    skip_ws()
    if (substr(src, pos, 1) == "}") {
      pos++
      return
    }
    while (pos <= len) {
      skip_ws()
      if (substr(src, pos, 1) != "\"") break
      key = parse_string()
      skip_ws()
      if (substr(src, pos, 1) == ":") pos++
      child = (path == "" ? key : path "." key)
      parse_value(child, depth + 1)
      skip_ws()
      sep = substr(src, pos, 1)
      if (sep == ",") {
        pos++
      } else if (sep == "}") {
        pos++
        return
      } else {
        return
      }
    }
  } else if (c == "[") {
    pos++
    skip_ws()
    if (substr(src, pos, 1) == "]") {
      pos++
      return
    }
    idx = 0
    while (pos <= len) {
      parse_value(path "[" idx "]", depth + 1)
      idx++
      skip_ws()
      sep = substr(src, pos, 1)
      if (sep == ",") {
        pos++
      } else if (sep == "]") {
        pos++
        return
      } else {
        return
      }
    }
  } else if (c == "\"") {
    val = parse_string()
    data[path] = val
    types[path] = "str"
  } else {
    start = pos
    while (pos <= len) {
      c = substr(src, pos, 1)
      if (c == "," || c == "}" || c == "]" || c == " " || c == "\t" || c == "\r" || c == "\n") {
        break
      }
      pos++
    }
    val = substr(src, start, pos - start)
    if (val == "null" || val == "") {
      types[path] = "null"
    } else if (val == "true" || val == "false") {
      data[path] = val
      types[path] = "bool"
    } else {
      data[path] = val
      types[path] = "num"
    }
  }
}

function fmt_tokens(n,    s) {
  if (n < 0) n = 0
  if (n >= 999500) {
    s = sprintf("%.1f", n / 1000000)
    sub(/\.0$/, "", s)
    return s "M"
  }
  if (n >= 9950) {
    return sprintf("%.0fk", n / 1000)
  }
  if (n >= 1000) {
    s = sprintf("%.1f", n / 1000)
    sub(/\.0$/, "", s)
    return s "k"
  }
  return sprintf("%.0f", n)
}

{
  src = (NR == 1 ? $0 : src "\n" $0)
}

END {
  len = length(src)
  pos = 1
  if (len > 0) {
    parse_value("", 0)
  }

  model = data["model.display_name"]
  if (model == "") model = data["model.id"]
  effort = data["model.effort"]
  if (model != "" && effort != "" && index(tolower(model), tolower(effort)) == 0) {
    model = model " (" effort ")"
  }

  used_tokens = 0
  has_cur = 0
  if (types["context_window.current_usage"] == "num") {
    used_tokens = data["context_window.current_usage"] + 0
    has_cur = 1
  } else {
    cu_in = data["context_window.current_usage.input_tokens"]
    cu_cr = data["context_window.current_usage.cache_read_input_tokens"]
    cu_cc = data["context_window.current_usage.cache_creation_input_tokens"]
    if (cu_in != "" || cu_cr != "" || cu_cc != "") {
      used_tokens = (cu_in + 0) + (cu_cr + 0) + (cu_cc + 0)
      has_cur = 1
    }
  }
  if (!has_cur && types["context_window.total_input_tokens"] == "num") {
    used_tokens = data["context_window.total_input_tokens"] + 0
  }

  has_pct = 0
  used_pct = 0
  ctx_size = (types["context_window.context_window_size"] == "num") ? (data["context_window.context_window_size"] + 0) : 0
  if (types["context_window.used_percentage"] == "num") {
    used_pct = data["context_window.used_percentage"] + 0
    has_pct = 1
  } else if (types["context_window.remaining_percentage"] == "num") {
    used_pct = 100 - (data["context_window.remaining_percentage"] + 0)
    has_pct = 1
  } else if (ctx_size > 0) {
    used_pct = (used_tokens * 100) / ctx_size
    has_pct = 1
  }
  if (used_pct < 0) used_pct = 0
  used_pct_int = int(used_pct + 0.5)

  ctx = "ctx " fmt_tokens(used_tokens)
  if (has_pct) {
    ctx = ctx " (" used_pct_int "%)"
  }

  if (model != "") {
    printf "%s · %s\n", model, ctx
  } else {
    printf "%s\n", ctx
  }
}
'
