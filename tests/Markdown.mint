/* Ported from outcome-front (FR-006) plus image and link-scheme cases from moadoc. */

suite "Components.Markdown" {
  test "renders the Markdown commonly used in issue descriptions" {
    <Components.Markdown
      content="## Objective\n\nShip **this** with [docs](https://example.com).\n\n- First item\n- Second item\n\n```bash\npnpm build\n```"
    />
    |> Test.Html.start()
    |> Test.Html.assertTextOf("h2", "Objective")
    |> Test.Html.assertTextOf("strong", "this")
    |> Test.Html.assertTextOf("a[href='https://example.com']", "docs")
    |> Test.Html.assertTextOf("ul li", "First item")
    |> Test.Html.assertTextOf("pre code", "pnpm build")
  }

  test "does not create links for unsafe protocols" {
    <Components.Markdown content="[click](javascript:alert)"/>
    |> Test.Html.start()
    |> Test.Html.assertTextOf("p", "click")
    |> Test.Context.assertOf(0,
      (element : Dom.Element) {
        Array.size(Dom.getElementsBySelector(element, "a"))
      })
  }

  test "renders http(s) images and drops other image schemes" {
    <Components.Markdown
      content="![logo](https://example.com/logo.png) ![bad](data:image/svg+xml,x) ![rel](/logo.png)"
    />
    |> Test.Html.start()
    |> Test.Html.assertElementExists(
      "img[src='https://example.com/logo.png'][alt='logo']")
    |> Test.Context.assertOf(1,
      (element : Dom.Element) {
        Array.size(Dom.getElementsBySelector(element, "img"))
      })
  }

  test "keeps raw HTML as visible text" {
    <Components.Markdown
      content="<script>alert(1)</script> <img src=x onerror=alert(1)> **b**"
    />
    |> Test.Html.start()
    |> Test.Context.assertOf(0,
      (element : Dom.Element) {
        Array.size(Dom.getElementsBySelector(element, "script, img"))
      })
    |> Test.Html.assertTextOf("strong", "b")
  }
}

suite "Modules.Markdown" {
  test "parses lists, quotes and headings" {
    Modules.Markdown.parse(
      "# Title\n\n1. one\n2. two\n\n> quoted\n> text\n\nplain\nline") == [
      MdBlock.Heading(1, "Title"),
      MdBlock.List(true, ["one", "two"]),
      MdBlock.Quote(["quoted", "text"]),
      MdBlock.Paragraph(["plain", "line"])
    ]
  }

  test "allows only safe link targets" {
    Modules.Markdown.safeHref("https://e.com") == Maybe.Just("https://e.com") && Modules.Markdown.safeHref(
      "http://e.com") == Maybe.Just("http://e.com") && Modules.Markdown.safeHref(
      "mailto:a@b.c") == Maybe.Just("mailto:a@b.c") && Modules.Markdown.safeHref(
      "/projects/1") == Maybe.Just("/projects/1") && Modules.Markdown.safeHref(
      "#section") == Maybe.Just("#section") && Modules.Markdown.safeHref(
      "JavaScript:alert(1)") == Maybe.Nothing && Modules.Markdown.safeHref(
      "data:text/html,x") == Maybe.Nothing && Modules.Markdown.safeHref(
      "java\tscript:alert(1)") == Maybe.Nothing
  }

  test "allows only http(s) image sources" {
    Modules.Markdown.safeImage("HTTPS://e.com/a.png") == Maybe.Just(
      "HTTPS://e.com/a.png") && Modules.Markdown.safeImage("http://e.com/a.png") == Maybe.Just(
      "http://e.com/a.png") && Modules.Markdown.safeImage("/a.png") == Maybe.Nothing && Modules.Markdown.safeImage(
      "javascript:alert(1)") == Maybe.Nothing
  }

  test "parses inline markup" {
    Modules.Markdown.inline("a `code` and *em* ~~gone~~") == [
      MdInline.Text("a "),
      MdInline.Code("code"),
      MdInline.Text(" and "),
      MdInline.Emphasis([MdInline.Text("em")]),
      MdInline.Text(" "),
      MdInline.Strike([MdInline.Text("gone")])
    ]
  }

  test "parses images as inline nodes" {
    Modules.Markdown.inline("![alt](https://e.com/a.png)") == [
      MdInline.Image("https://e.com/a.png", "alt")
    ]
  }

  test "handles long descriptions without deep recursion" {
    Array.size(Modules.Markdown.inline(String.repeat("word ", 2000))) == 1
  }
}
