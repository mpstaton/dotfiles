# groff

groff typesets plain text into a nice PDF. Keep the writing itself in Markdown (easy to edit,
search, and reuse) and use groff only for the finished print/PDF version.

## Setup

`bootstrap.sh` + `Brewfile` install `groff`, `pandoc`, `ghostscript`. `zsh/zshrc` sets
`GROFF_TMAC_PATH` to `groff/tmac/` so your own macros are found on every machine.

## Use

```sh
md2pdf essay.md                 # zsh function: Markdown -> groff -ms + personal.tmac -> essay.pdf
groff -ms -mpersonal -k -Tpdf essay.ms > essay.pdf   # hand-written groff source
pdfmom letter.mom > letter.pdf  # the `mom` macro set, nicer defaults for books/letters
```

(`-k` runs `preconv` so UTF-8 quotes and accents come out right. pandoc's default `pdfroff`
engine isn't shipped by Homebrew's groff, which is why `md2pdf` pipes to `groff -Tpdf` instead.)

## Files

- `tmac/personal.tmac` — page size, margins, font, and leading. Edit it to change the house style.
