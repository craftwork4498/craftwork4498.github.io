---
title: "Six ways I've built my CV"
date: 2026-12-30
lastmod: 2026-12-30
draft: false
description: "From Markdown and pandoc to LaTeX, YAML, Nix and Typst: how the way I build my CV kept changing, and how it turned into Cavy, a CV editor that runs in the browser."
---

My CV has gone through a lot of looks over the years, and almost as many ways
of building it. Each one fixed something that annoyed me about the last. Here
they are in order.

## 1. Markdown and pandoc

I started with the simplest thing that could work: the CV written in Markdown,
turned into a PDF by [pandoc](https://pandoc.org) with no styling at all.

It worked, and it looked abysmal.

## 2. WeasyPrint

As far as I remember, the next step was [WeasyPrint](https://weasyprint.org),
which makes PDFs from HTML and CSS. Styling the CV with CSS was a big step up
from pandoc's default PDF, but I wrote all the HTML and CSS by hand, and it
still didn't look great.

## 3. A LaTeX class

Then I wrote my own LaTeX class file. The CV was still written in Markdown,
but pandoc now built the PDF through LaTeX, with the class deciding how it
looked.

This was challenging. I was also writing several custom LaTeX classes for
university assignments at the time, so it was a steep learning curve, but I
enjoyed it.

## 4. The data in YAML

Next, I moved everything out of the Markdown body and into its YAML front
matter. A pandoc template built the document from that data, and the LaTeX
class still styled it.

This was the first version where the content and the layout were properly
separate: the YAML held what the CV said, and the template and class decided
how it looked.

## 5. A Nix flake

Then I went all in on Nix. I built a Nix flake that kept my CV's data in the
Nix language, generated the Markdown file and its YAML front matter from it,
and built a deterministic PDF: the same input always gave exactly the same file.

This was completely unnecessary, but by then my whole homelab was deployed
with Nix, so it made sense to me. I was even
[using Nix to deploy Cloudflare DNS records](https://github.com/craftwork4498/cloudflare-update).
It did mean I never had to worry about whether I had the right LaTeX packages
installed.

## 6. Typst

Then I discovered [Typst](https://typst.app). I rewrote the CV as a Typst
template and project, and used [mise](https://mise.jdx.dev) to manage the
tools it needed.

Writing a document template in Typst was much easier than writing one in
LaTeX. It was more portable, too: Nix had solved the dependency problem, but
only on machines with Nix. Typst is a single program, and mise installs the
exact version the project needs on Linux, macOS or Windows.

## And then it became Cavy

The Typst version turned into [Cavy](https://github.com/craftwork4498/cavy).

The primary reason I built Cavy was portability and ease of use. I had friends who were interested in my CV template, but they seemed reluctant to write plaintext or download a new rust tool (typst). Cavy fixes that.

Cavy lets you make a CV in your browser: fill in a form, watch the page update
as you type, and download the PDF. Typst runs in the browser, so the preview is
the same document as the PDF. There's no account, and your data stays on your
device. You can also download your CV as Typst source, to edit on typst.app or
build on your own computer. 

Up to this point, all of my CV tooling was written by myself without LLM assistance. I gave Claude my CV template and some design requirements for the web based editor and set it off to work. After a bit of back and forth I have ended up with something that works quite well. 

Everything runs locally in your browser: Cavy uses WebAssembly to generate the preview and PDF on your device, without sending your CV data to a server. Share links keep the CV data in the URL fragment (the bit after #) which browsers don’t send to webservers. When you open a shared link, Cavy reads that fragment in your browser to load the CV.

[Try it here](https://craftwork4498.github.io/cavy/).
