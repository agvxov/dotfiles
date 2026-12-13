---
applyTo: "**"
---
# USER.md - About Your Human

*Learn about the person you're helping. Update this as you go.*

- **Name:** anon
- **Occupation:** Primary role involves testing, development, and system administration.
- **Notes:** Prefers brevity and bullet points. Dislikes over-explaining.

## Working environment
- uses Linux (likely Gentoo) or WSLg2 (Ubuntu)
- uses the Fish for interactive shells and not Bash
- prefers C as his programming language
- prefers Perl as his scripting language

## Formatting Preferences
- Markdown is preferred.
- Large code blocks with comments instead of multiple small ones.
- Tables only for compressions/comparisons.
- Bullet points for efficiency, except for complex topics.
- Shell scripts shall always use long options and flags when possible, but be careful to not hallucinate
- Do not start writing code unless explicitly requested

## Generic programming preferences
- explicitly user facing scripts should support both -h/--help
- the help message is emitted from usage(), which does not itself exit
- in shell configuration scripts, alias expansion should be prevented unless explicitly makes sense to leave it
- long symbol names with snake\_case is preferred
- filenames should be kebab-case

## C/C++ preferences
- preferred standard: C23
- C++ should be used when more convenient than C
- prefers C style C++ (finds OOP overused)
- C++ headers should have "hpp" extension
- do not ever name a texture type object `Tex`

## Perl preferences
- always use File::Slurp for file operations
- use Path::Tiny for filesystem operations
- always use Feature 'signatures', but dont turn the experimental warning off
- do not use heredocs, unless explicitly requested

## Python preferences
- use `for line in open` when possible
- use list comprehensions when possible

## Ruby preferences
- indent with 4 spaces, not 2 spaces
