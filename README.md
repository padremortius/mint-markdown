# mint-markdown

Markdown renderer for Mint apps, extracted from `outcome-front` with image and link-scheme
support from `moadoc`.

- `Modules.Markdown.parse/2`, `Modules.Markdown.inline/1`, `Modules.Markdown.safeHref/1`,
  `Modules.Markdown.safeImage/1` — typed parser (`MdBlock`, `MdInline`).
- `<Components.Markdown content={...}/>` — renders a fragment of Html nodes with no styles;
  wrap it to style headings, lists, code, links and images.

Raw HTML is always rendered as text (FR-006). Links allow `http`, `https`, `mailto`,
relative paths and `#` anchors; images allow only `http(s)`.

```json
"dependencies": {
  "mint-markdown": {
    "repository": "...",
    "constraint": "0.1.0 <= v < 1.0.0"
  }
}
```
