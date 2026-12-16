# NullRoot's site

https://prabhu-mishra.github.io/NullRoot-Shell/ is served from this branch (`gh-pages`). One page, no build step: `index.html` and `assets/`.

- **Look at it while you change it:** `python3 preview.py`, then open http://localhost:4173. It reloads when you save.
- **Publish:** commit and push to `gh-pages`. The shell itself lives on `main`.

`try.html` is a small NullRoot desktop that runs in the browser. Both pages share `assets/nr.js`: theme colours made by matugen, the tool the shell uses, and the code that takes colours from a photo. `assets/settings-index.js` is the list behind the Settings search.

Momo is `assets/momo.js`, used by both pages. Her art and sounds (`assets/momo/`) come from the shell. She answers with simple rules in the browser, and nothing typed to her is sent anywhere.
