# Input: the bookmark tree (TOML converted to JSON). Every table is a folder,
# its `links` list holds the bookmarks, either "url" or { title, url }.
# Output: Firefox bookmarks.html, or qutebrowser urls lines with
# --arg format qutebrowser.

def esc: gsub("&"; "&amp;") | gsub("<"; "&lt;") | gsub(">"; "&gt;") | gsub("\""; "&quot;");

def indent($depth): [range($depth) | "    "] | join("");

def link($path):
  if type == "string" then { title: ., url: . }
  elif type == "object" and (.url | type) == "string" then { title: (.title // .url), url }
  else error("invalid link in \($path): \(tojson)")
  end;

def links($path):
  (.links // []) as $links
  | if ($links | type) != "array" then error("links in \($path) must be a list")
    else $links[] | link($path)
    end;

def folders($path):
  to_entries[]
  | select(.key != "links")
  | if (.value | type) != "object" then error("\($path)\(.key) must be a table or links")
    else .
    end;

def html($depth; $path):
  (links($path) | "\(indent($depth))<DT><A HREF=\"\(.url | esc)\">\(.title | esc)</A>"),
  (folders($path)
    | .key as $name
    | "\(indent($depth))<DT><H3>\($name | esc)</H3>",
      "\(indent($depth))<DL><p>",
      (.value | html($depth + 1; "\($path)\($name)/")),
      "\(indent($depth))</DL><p>");

def qutebrowser($path):
  (links($path) | "\(.url) \(.title)"),
  (folders($path) | .key as $name | .value | qutebrowser("\($path)\($name)/"));

if $format == "qutebrowser" then
  qutebrowser("/")
else
  "<!DOCTYPE NETSCAPE-Bookmark-file-1>",
  "<META HTTP-EQUIV=\"Content-Type\" CONTENT=\"text/html; charset=UTF-8\">",
  "<TITLE>Bookmarks</TITLE>",
  "<H1>Bookmarks Menu</H1>",
  "<DL><p>",
  html(1; "/"),
  "</DL>"
end
