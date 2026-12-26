/* Renders Modules.Markdown blocks; styling belongs to the wrapping component (FR-006). */
component Components.Markdown {
  property content : String

  fun inlines (nodes : Array(MdInline)) : Array(Html) {
    Array.map(nodes,
      (node : MdInline) {
        case node {
          MdInline.Text(text) => <>text</>
          MdInline.Code(text) => <code>text</code>

          MdInline.Link(href, children) =>
            <a href={href} target="_blank" rel="noreferrer noopener">
              inlines(children)
            </a>

          MdInline.Image(src, alt) => <img src={src} alt={alt}/>

          MdInline.Strong(children) => <strong>inlines(children)</strong>
          MdInline.Strike(children) => <del>inlines(children)</del>
          MdInline.Emphasis(children) => <em>inlines(children)</em>
        }
      })
  }

  /* Lines of a paragraph or quote, joined with <br>. */
  fun lines (values : Array(String)) : Array(Html) {
    Array.mapWithIndex(values,
      (value : String, index : Number) {
        <span>
          if index > 0 {
            <br/>
          }

          inlines(Modules.Markdown.inline(value))
        </span>
      })
  }

  fun block (item : MdBlock) : Html {
    case item {
      MdBlock.Heading(level, text) =>
        {
          let children =
            inlines(Modules.Markdown.inline(text))

          case level {
            1 => <h1>children</h1>
            2 => <h2>children</h2>
            3 => <h3>children</h3>
            4 => <h4>children</h4>
            5 => <h5>children</h5>
            => <h6>children</h6>
          }
        }

      MdBlock.Paragraph(values) => <p>lines(values)</p>

      MdBlock.List(ordered, items) =>
        {
          let children =
            for item of items {
              <li>inlines(Modules.Markdown.inline(item))</li>
            }

          if ordered {
            <ol>children</ol>
          } else {
            <ul>children</ul>
          }
        }

      MdBlock.Quote(values) => <blockquote>lines(values)</blockquote>

      MdBlock.Code(language, code) =>
        <pre><code data-language={language}>code</code></pre>
    }
  }

  fun render : Html {
    <>
      for item of Modules.Markdown.parse(content) {
        block(item)
      }
    </>
  }
}
