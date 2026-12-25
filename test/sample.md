---
title: richmd-mode sample
tags: [markdown, emacs]
---

# richmd-mode sample

This buffer exercises every construct that `richmd-mode` renders.
Toggle it with `M-x richmd-mode` and move point over the styled
spans to edit their text in place.

## Heading level 2 with **bold**, `code`, and [a link](https://example.com)

### Heading level 3
#### Adjacent heading level 4

##### Heading level 5

###### Heading level 6

Setext-style heading 1
======================

Setext-style heading 2
----------------------

## Inline styles

Plain body text rendered with a proportional face, then **bold**,
*italic*, _italic too_, ~~strikethrough~~ and `inline code`.

Adjacent emphasis: *one* *two* *three*. Nested styles: **bold _italic_**
and ~~strike **bold**~~. 日本語**太字**です。東京*斜体*と東京_未強調_。

A link to the [project page](https://github.com/conao3/richmd-mode.el)
and a bare reference: see [docs](https://example.com) for details.
Click a link label to edit it, or use <kbd>C-c C-o</kbd> or Control-click to follow it.

An inline image: ![project banner](https://raw.githubusercontent.com/conao3/files/master/blob/headers/png/richmd-mode.el.png)

Autolinks: <https://example.com> and bare URL https://example.org are
both detected, including in parentheses (https://example.org) and before
Japanese punctuation https://example.org。 An email <user@example.com>
also renders as a link.

A [link with a title](<https://example.com/docs> 'Documentation') and
[`code`](https://example.com) in a link label.
Press <kbd>Enter</kbd> to continue.<br>This starts a new visual line.
An inline <!-- This comment is hidden. --> comment stays hidden.

Reference-style links: see [the repo][repo] or the [docs][] for help.

[repo]: https://github.com/conao3/richmd-mode.el
[docs]: https://example.com/docs "Documentation"

Footnotes: a claim that needs sourcing[^src] and another one[^2].
Follow either marker, then use <kbd>C-u C-SPC</kbd> to return.

[^src]: A primary source backing the claim.
[^2]: Some additional context that lives at the bottom of the page.

    This note continues with **formatted text** in a second paragraph.

## Blockquotes

> A single-level blockquote.
>
> > ### A nested blockquote
> > - [X] A task in the quote with a footnote[^2].
> >
> > ```c++
> > auto result = value * value;
> > ```

## Alerts

> [!NOTE]
> Useful information that users should know, even when skimming.

> [!TIP]
> Helpful advice for doing things better or more easily.

> [!IMPORTANT]
> Key information users need to know to achieve their goal.

> [!WARNING]
> Urgent info that needs immediate user attention to avoid problems.

> [!CAUTION]
> Advises about risks or negative outcomes of certain actions.

## Lists

- Unordered item
  - Nested item (deeper bullet glyph)
    - Even deeper
- Back to top level
- A long unordered item wraps under its text when the window is narrow. The continuation stays aligned without adding spaces to the Markdown source.

1. Ordered item
2. Second item
3. Third item
4. A long ordered item wraps under its text when the window is narrow. The continuation stays aligned with the first word of the item.

- A list item with an indented continuation
  that joins the same rendered paragraph.

  A second paragraph stays aligned with the item text when it wraps.

  ```tsx
  const message = "**literal text**";
  ```

### Task list

- [ ] Click the square or press <kbd>C-c C-c</kbd> to complete this task.
- [X] Click the text to edit this completed task.
1) [ ] An ordered task
- [ ] A long open task wraps under its text when the window is narrow. The continuation stays aligned after the checkbox, with both lines in the same task.

## Horizontal rule

Above the rule.

---

Below the rule.

## Code block

Fenced block without a language:

```
plain preformatted text
no language tag
```

The language tag enables syntax highlighting for this fenced block:

```emacs-lisp
(defun richmd-mode-sample ()
  "Inline `code` markers inside a block stay verbatim."
  (message "| pipes | are | not | a | table | here |"))
```

An indented code block uses a 4-space prefix instead of a fence:

    (defun add (a b) (+ a b))
    (add 3 4)

## Tables

A left/right aligned table:

| Language | Stars |
|:---------|------:|
| Emacs    |    30 |
| Org      |     9 |
| Markdown |  1234 |

A centered column:

| Key | Value     |
|:---:|:---------:|
| a   | first     |
| bb  | second    |
| ccc | third row |

Empty and omitted body cells:

| Name  | Role   |
|:------|:-------|
| Alice |        |
| Bob
| Cara  | Editor | ignored |

A table without outer pipes:

Name | Role
---- | ----
Alice | Author
Bob | Reviewer

## Editing edge cases ###

Click a character in **bold text**, _italic text_, or a
[link with balanced parentheses](https://example.com/a_(b)).
Escaped \*asterisks\*, __bold with underscores__, and ***bold italic***.
Inline code keeps its markers: `**stars**` and ``a`b``.

* * *

1) An ordered item using a closing parenthesis.

Label | Value
----- | -----
東京 🧪 | Left \| right
Kyoto | A footnote[^2]

~~~text
Tildes can fence code that contains `backticks` or **stars**.
~~~

````text
A shorter run of ``` stays within the fence.
```
````

## Editing across styles

Select part of **bold text** through part of _italic text_ and replace it.
The remaining text on either side keeps its style, and Undo restores the
whole selection. This **emphasis
continues on the next source line**. Inline code can wrap in the source
as well: `one two
three`.

Label | Details | Right
:---- | :------ | ----:
**太字** | [linked text](https://example.org) | `code`
_italic_ | ~~struck~~ plus **strong** | 200
plain | `a\|b` and left \| right | —
mixed | **bold _nested_** and ![icon](photo.png) | 4

| One column |
| ---------- |
|            |

## Heading at the end of the sample

## Delimiter runs and link syntax

**Bold with *nested italic***, ***bold** inside italic*, and ~one tilde~.
**https://example.com** and https://example.com/__init__/a keep their exact URLs.
A [link label that continues
on the next line](https://example.com) and a [reference][Spaced  Label].

[spaced label]:https://example.com/a\(b\) 'Title'

  Indented setext heading
  ---

### Code directly after a heading
    indented code
