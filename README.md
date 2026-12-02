# ZyN7: a web browser and its JavaScript engine, written in Oberon on a phone
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24756580.svg)](https://doi.org/10.5281/zenodo.24756580)

ZyN7 is a web browser written in Oberon‑07 and compiled on a Samsung Galaxy A15 with **Byz7** (OLL2, an Oberon‑07 → LLVM compiler that runs on the phone), without a desktop computer. It is the browser that used to be called **Ozana**. Since version 25 of Ozana it runs the pages' JavaScript in its own engine, also called **ZyN7**, so the browser now carries the engine's name.

*Română mai jos.*

## What it does

- **Its own JavaScript engine, ZyN7 (`ZyN7v7.Mod`).** The engine is a tree‑walking interpreter with its own garbage collector. It supports:
  - functions and closures, arrow functions, `let`/`const`, template strings, destructuring and spread;
  - `class` with `extends`, `super`, getters, setters and `#private` fields;
  - regular expressions, written from scratch;
  - `Promise`, `async`/`await`, `Map`/`Set`, JSON, `Math`, and the methods of strings and arrays.
- **The page (`ZyN7Dom12.Mod`).** This module handles:
  - the DOM: `querySelector`, `classList`, `innerHTML`, `addEventListener`, timers;
  - scripts loaded from other sites;
  - `fetch` with `.then` and with `await`, even inside a tap handler;
  - the CSS that hides or shows parts of a page, from `<style>` and from stylesheet files, including `@media` for a phone screen.
- **Its own HTTPS.** TLS 1.3 is written in Oberon (X25519, ChaCha20‑Poly1305, AES‑GCM, SHA‑2, HKDF), and so is the X.509 certificate check against 116 Mozilla roots. Pages arrive **gzip**‑packed and are unpacked in Oberon (`Gz2.Mod`): CNN came as 657 KB instead of 3.4 MB.
- **Pictures** (JPEG, PNG, GIF, WEBP) are decoded in Oberon. **Films** from PeerTube, the Internet Archive and Wikimedia Commons play in the browser's own player. The PHONE button hands a film to the phone's own player.
- **YouTube** won't give its films to a small browser: it requires proof, produced by its own code, that you are not a bot. When YouTube refuses, ZyN7 hands the film to the phone's YouTube app or NewPipe.
- `nora:jsconsole` shows what the page's scripts wrote, and where the time of the last page went: the net, the first byte, KB over the net and unpacked, the JavaScript, and reading and laying out the page.

## What it does not do (yet)

- `:hover`, `:not`, `+`, `~` in CSS. Layout follows the browser's own reading of the page, not the site's CSS boxes.
- Pages bigger than 4 MB once unpacked are cut at 4 MB.
- `await` is synchronous. When it meets a fetch that is still waiting, the page runs again from the start once the answer has come, and your taps are replayed in their order.

## Build it, on the phone

In Byz7, with the window `window/ecran-cubn51.dex` copied as `ecran.dex` into its tools folder, and the `.Mod` files from `src/` in the Byz7 home folder (prompt `byz7:~>`):

```
OLL2.Apk Motor2.Mod OllGL4.Mod OllGL7.Mod OllGL6t.Mod Synth9.Mod Text1.Mod Keys1.Mod Fs2.Mod Gazda4.Mod Desk6.Mod Pic6.Mod Filme1.Mod Tcp3.Mod Cifru2.Mod Aes1.Mod Hash5.Mod Mare3.Mod Radacini1p1.Mod Radacini1p2.Mod Radacini1p3.Mod Radacini1.Mod Cert4.Mod Tls8.Mod Gz2.Mod Http11.Mod Tub1.Mod ZyN7v7.Mod ZyN7Dom12.Mod Nora49.Mod ZyN7Browser1.Mod "ZyN7"
```

The result is an Android app with its own name and icon.

## The files

| File | What it is |
|---|---|
| `ZyN7Browser1.Mod` | The app: the browser alone, named ZyN7 |
| `Nora49.Mod` | The browser: HTML reader, layout, tabs, history, player, nora: pages |
| `ZyN7v7.Mod` | The JavaScript engine (assembled from `test-bed/src/zyn/a … x.Mod`) |
| `ZyN7Dom12.Mod` | The page: DOM, events, timers, fetch, JSON.parse, CSS (from `k0 … k5, j2.Mod`) |
| `Http11.Mod`, `Gz2.Mod` | HTTP/1.1 with redirects, chunked bodies, POST, cookies; gzip/DEFLATE |
| `Tls8.Mod`, `Cert4.Mod`, `Cifru2.Mod`, `Aes1.Mod`, `Hash5.Mod`, `Mare3.Mod`, `Radacini1*.Mod` | TLS 1.3, certificates, ciphers, hashes, big numbers, the root certificates |
| `Pic6.Mod`, `Filme1.Mod`, `Tub1.Mod` | Pictures; free films; YouTube search |
| `Motor2`, `OllGL4/6t/7`, `Desk6`, `Text1`, `Keys1`, `Fs2`, `Gazda4`, `Synth9`, `Tcp3` | The frame loop, drawing on the graphics card, the look, the keyboard, files, sound, the TCP pipe |
| `window/ecran-cubn51.dex` | The thin Android part, spoken to through small files |

## The test bed

`test-bed/` checks the engine on a computer, with **oberonc** (the JVM Oberon‑07 compiler by Luca Boasso) and one change, `oberonc-lax.patch`: unused names don't stop the compiler, as in OLL.

```
python3 env/make-zyn.py                       # src/zyn/*.Mod -> src/ZyN7v7.Mod, src/ZyN7Dom12.Mod
TESTMOD=TestZ python3 env/jstest.py           # 16 JavaScript programs, the same output as node
python3 env/domtest.py                        # 7 pages, the same as jsdom
```

Set `OZ_OBERONC` to the folder of the compiled oberonc classes. On 2 December 2026, 16 of 16 programs gave the same output as node and 7 of 7 pages gave the same result as jsdom. Gz2 unpacked 16 gzip files made by Python at levels 0, 1, 6 and 9, byte for byte.

## Who

Ion Paraschiv (Pion), Jahbalon Research, Iași, with Claude (Anthropic). MIT License.

---

## Pe scurt, în română

ZyN7 e un browser scris în Oberon‑07 și compilat pe telefon (Galaxy A15) cu Byz7, fără calculator. Înainte se numea Ozana; acum poartă numele motorului ei de JavaScript, ZyN7, scris tot în Oberon. Are propriul HTTPS (TLS 1.3 în Oberon), primește paginile arhivate cu gzip și le dezarhivează singur, rulează scripturile paginilor (DOM, `fetch`, `async`/`await`, clase, regex, Map/Set), ascunde ce ascunde CSS-ul paginii și decodează singur pozele. Linia de build e mai sus; testele din `test-bed/` compară motorul cu node și jsdom.
