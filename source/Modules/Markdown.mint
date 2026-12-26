/*
Markdown parser shared by Mint apps (ported from outcome-front, FR-006).
   It only builds typed nodes and Html text nodes, so raw HTML stays visible text.
*/
type MdBlock {
  Heading(Number, String)
  Paragraph(Array(String))
  List(Bool, Array(String))
  Quote(Array(String))
  Code(String, String)
}

type MdInline {
  Text(String)
  Code(String)
  Link(String, Array(MdInline))
  Image(String, String)
  Strong(Array(MdInline))
  Strike(Array(MdInline))
  Emphasis(Array(MdInline))
}

module Modules.Markdown {
  const FENCE = "^ {0,3}```\\s*([\\w+-]*)\\s*$"
  const FENCE_END = "^ {0,3}```\\s*$"
  const HEADING = "^ {0,3}([#]{1,6})\\s+(.+?)\\s*[#]*\\s*$"
  const UNORDERED = "^ {0,3}[-*+]\\s+(.+)$"
  const ORDERED = "^ {0,3}\\d+[.)]\\s+(.+)$"
  const QUOTE = "^ {0,3}>\\s?"
  const LINK = "^(!?)\\[([^\\]]*)\\]\\(([^)\\s]+)(?:\\s+\"[^\"]*\")?\\)"
  const STRONG = "^(\\*\\*|__)(.+?)\\1"
  const STRIKE = "^~~(.+?)~~"
  const EMPHASIS = "^(\\*|_)([^\\s].+?)\\1"
  const SPECIALS = ["`", "[", "!", "*", "_", "~"]

  /* Captures of pattern in value, or [] when it does not match. */
  fun exec (pattern : String, value : String) : Array(String) {
    Regexp.exec(Regexp.create(pattern), value)
  }

  fun matches (pattern : String, value : String) : Bool {
    Regexp.match(Regexp.create(pattern), value)
  }

  fun group (captures : Array(String), index : Number) : String {
    Maybe.withDefault(Array.at(captures, index), "")
  }

  fun isBlockStart (line : String) : Bool {
    matches("^ {0,3}[#]{1,6}\\s+", line) || matches(UNORDERED, line) || matches(
      ORDERED, line) || matches(QUOTE, line) || matches("^ {0,3}```", line)
  }

  fun line (lines : Array(String), index : Number) : String {
    Maybe.withDefault(Array.at(lines, index), "")
  }

  /* Lines from index on while they match; returns the collected items and the next index. */
  fun collect (
    lines : Array(String),
    index : Number,
    accept : Function(String, Maybe(String)),
    items : Array(String)
  ) : Tuple(Array(String), Number) {
    if index >= Array.size(lines) {
      {items, index}
    } else {
      case accept(line(lines, index)) {
        Maybe.Just(item) =>
          collect(lines, index + 1, accept, Array.push(items, item))

        Maybe.Nothing => {items, index}
      }
    }
  }

  fun capture (pattern : String) : Function(String, Maybe(String)) {
    (value : String) {
      let captures =
        exec(pattern, value)

      if Array.isEmpty(captures) {
        Maybe.Nothing
      } else {
        Maybe.Just(group(captures, 1))
      }
    }
  }

  fun parse (markdown : String) : Array(MdBlock) {
    let normalized =
      String.replaceAll(String.replaceAll(markdown, "\r\n", "\n"), "\r", "\n")

    blocks(String.split(normalized, "\n"), 0, [])
  }

  fun blocks (
    lines : Array(String),
    index : Number,
    result : Array(MdBlock)
  ) : Array(MdBlock) {
    if index >= Array.size(lines) {
      result
    } else {
      let current =
        line(lines, index)

      let fence =
        exec(FENCE, current)

      let heading =
        exec(HEADING, current)

      if String.isBlank(current) {
        blocks(lines, index + 1, result)
      } else if Array.isNotEmpty(fence) {
        case collect(lines, index + 1,
          (value : String) {
            if matches(FENCE_END, value) {
              Maybe.Nothing
            } else {
              Maybe.Just(value)
            }
          }, []) {
          {code, after} =>
            blocks(lines, after + 1,
              Array.push(result,
                MdBlock.Code(group(fence, 1), String.join(code, "\n"))))
        }
      } else if Array.isNotEmpty(heading) {
        blocks(lines, index + 1,
          Array.push(result,
            MdBlock.Heading(String.size(group(heading, 1)), group(heading, 2))))
      } else if matches(UNORDERED, current) || matches(ORDERED, current) {
        let ordered =
          matches(UNORDERED, current) == false

        let pattern =
          if ordered {
            ORDERED
          } else {
            UNORDERED
          }

        case collect(lines, index, capture(pattern), []) {
          {items, after} =>
            blocks(lines, after,
              Array.push(result, MdBlock.List(ordered, items)))
        }
      } else if matches(QUOTE, current) {
        case collect(lines, index,
          (value : String) {
            if matches(QUOTE, value) {
              Maybe.Just(
                Regexp.replace(Regexp.create(QUOTE), value,
                  (match : Regexp.Match) { "" }))
            } else {
              Maybe.Nothing
            }
          }, []) {
          {quoted, after} =>
            blocks(lines, after, Array.push(result, MdBlock.Quote(quoted)))
        }
      } else {
        case collect(lines, index + 1,
          (value : String) {
            if String.isBlank(value) || isBlockStart(value) {
              Maybe.Nothing
            } else {
              Maybe.Just(value)
            }
          }, [current]) {
          {paragraph, after} =>
            blocks(lines, after,
              Array.push(result, MdBlock.Paragraph(paragraph)))
        }
      }
    }
  }

  /* Only http, https, mailto and relative/# links stay clickable. */
  fun safeHref (href : String) : Maybe(String) {
    let value =
      String.trim(href)

    let scheme =
      Array.at(exec("^([a-zA-Z][a-zA-Z0-9+.-]*):", value), 1)

    if String.isEmpty(value) {
      Maybe.Nothing
    } else {
      case scheme {
        Maybe.Just(name) =>
          if Array.contains(["http", "https", "mailto"],
            String.toLowerCase(name)) {
            Maybe.Just(value)
          } else {
            Maybe.Nothing
          }

        /* No scheme: a relative link, unless something like "java\tscript:" hides one. */
        Maybe.Nothing =>
          {
            let prefixEnd =
              ["/", "?", "#"]
              |> Array.map(
                (mark : String) {
                  Maybe.withDefault(String.indexOf(value, mark),
                    String.size(value))
                })
              |> Array.min()
              |> Maybe.withDefault(String.size(value))

            if String.contains(String.takeStart(value, prefixEnd), ":") {
              Maybe.Nothing
            } else {
              Maybe.Just(value)
            }
          }
      }
    }
  }

  /* Images are limited to http(s) URLs. */
  fun safeImage (href : String) : Maybe(String) {
    let value =
      String.trim(href)

    let lower =
      String.toLowerCase(value)

    if String.startsWith(lower, "http://") || String.startsWith(lower,
      "https://") {
      Maybe.Just(value)
    } else {
      Maybe.Nothing
    }
  }

  /* Index of the next character that may start inline markup, after position 0. */
  fun nextSpecial (value : String) : Number {
    let rest =
      String.dropStart(value, 1)

    SPECIALS
    |> Array.map(
      (special : String) {
        Maybe.withDefault(String.indexOf(rest, special), String.size(rest)) + 1
      })
    |> Array.min()
    |> Maybe.withDefault(String.size(value))
  }

  fun inline (value : String) : Array(MdInline) {
    scan(value, [])
  }

  fun scan (value : String, result : Array(MdInline)) : Array(MdInline) {
    if String.isEmpty(value) {
      result
    } else {
      let codeEnd =
        if String.startsWith(value, "`") {
          String.indexOf(String.dropStart(value, 1), "`")
        } else {
          Maybe.Nothing
        }

      let link =
        exec(LINK, value)

      let strong =
        exec(STRONG, value)

      let strike =
        exec(STRIKE, value)

      let emphasis =
        exec(EMPHASIS, value)

      case codeEnd {
        Maybe.Just(end) =>
          scan(String.dropStart(value, end + 2),
            Array.push(result,
              MdInline.Code(String.takeStart(String.dropStart(value, 1), end))))

        Maybe.Nothing =>
          if Array.isNotEmpty(link) {
            let node =
              case safeHref(group(link, 3)) {
                Maybe.Just(href) =>
                  if group(link, 1) == "!" {
                    case safeImage(href) {
                      Maybe.Just(src) => MdInline.Image(src, group(link, 2))
                      Maybe.Nothing => MdInline.Text(group(link, 2))
                    }
                  } else {
                    MdInline.Link(href, inline(group(link, 2)))
                  }

                Maybe.Nothing => MdInline.Text(group(link, 2))
              }

            scan(String.dropStart(value, String.size(group(link, 0))),
              Array.push(result, node))
          } else if Array.isNotEmpty(strong) {
            scan(String.dropStart(value, String.size(group(strong, 0))),
              Array.push(result, MdInline.Strong(inline(group(strong, 2)))))
          } else if Array.isNotEmpty(strike) {
            scan(String.dropStart(value, String.size(group(strike, 0))),
              Array.push(result, MdInline.Strike(inline(group(strike, 1)))))
          } else if Array.isNotEmpty(emphasis) {
            scan(String.dropStart(value, String.size(group(emphasis, 0))),
              Array.push(result, MdInline.Emphasis(inline(group(emphasis, 2)))))
          } else {
            let after =
              nextSpecial(value)

            scan(String.dropStart(value, after),
              Array.push(result, MdInline.Text(String.takeStart(value, after))))
          }
      }
    }
  }
}
