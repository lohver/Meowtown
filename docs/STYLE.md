# Style guide

Nostalgic, cosy pixel art with a soft modern interface around it. Consistency matters more than detail.

## Colours

| Use | Colour |
|---|---|
| Background (cream) | #FFF6E9 |
| Cards | #FFFFFF |
| Ink (text, outlines, primary buttons) | #3B2A2A |
| Secondary text | #6F5449 |
| Tab bar background | #FFFDF8, top border #EFE1CF |
| Soft fill (segments, bars) | #F3E6D6 |
| Peach fill (icon tiles) | #FDEBD3 |
| Card borders | #E6D3BF |
| Walk progress | #E8873A |
| Project progress | #3B6D11 |
| Highlight ring | #F2C14E |
| Danger | #A32D2D |

Coats (outline o, body b, stripe s, chest c, pink p, eye e):

- Calico: o #3B2A2A, b #FFF7EE with patches #E8873A and #2B2730, p #F08AA0, e #3B2A2A
- Ginger: o #3B2A2A, b #F0A04B, s #C8702A, c #FFF7EE
- Black: o #141114, b #2B2730, s #3D3744, e #E8D44D
- Tuxedo: o #141114, b #2B2730, c #FFFFFF, e #E8D44D
- Grey: o #2C2C2A, b #9AA3AD, s #6B7480, c #E6E9EC
- Brown: o #3B2A2A, b #B08968, s #7F5539, c #EDE0D4
- White: o #5F5E5A, b #FFFFFF, s #F1EFE8, e #378ADD

## Sprites

- Defined as text grids, one character per pixel, mapped through the coat palette. See `Packages/MeowtownCore/Sources/MeowtownCore/Sprites`.
- Sitting cat 17 x 16, walking cat 20 x 13, sleeping cat 20 x 9, head 8 x 8.
- Rooms are drawn on a 320 x 240 grid; town tiles are 16 x 16.
- Characters have a dark outline. Scenery has none.
- Always scale by whole numbers with nearest-neighbour sampling, so pixels stay crisp.
- Outfits sit on the head at a fixed anchor and follow the pose.

## Type

- Titles and Mochi's voice (speech bubbles, diary): Pixelify Sans, semibold.
- Everything else: the system font (SF Pro), supporting Dynamic Type.
- Sentence case everywhere. No all-caps labels, no letter-spacing, no middle dots, no pill badges, no underlines under headings. Hyphens, not en dashes.

## Layout

- Cards: white, 20 point corners, 16 point padding.
- Buttons: 50 points tall, 16 point corners. Primary: ink fill, cream text. Secondary: white with a #E6D3BF border.
- Touch targets at least 44 x 44 points.
- iPhone Duo open: two halves; nothing tappable in the middle 48 points.

## Hint and helper text
- One short sentence. Say what to do or what happens, then stop.
- Don't restate the rules behind it (no "Never strangers", "Looks only", "Only spare finds are used, so...").
- No reassurance stacked on top ("No worries", "They aren't told, and anything you built together stays").
- If a rule matters, the design should show it, not a paragraph explain it.

- Sheets: every sheet sets `presentationBackground(Theme.cream)` so the whole sheet is one colour. Painting only the content leaves the system's see-through glass around it.
- No "x of y" counts in headings or tabs; they read like a dashboard. If a total matters, say it once in a plain sentence ("You've met 5 cats. 20 more are out there."). Progress bars on a build can show "3 of 6".
- Port the board's art, don't redraw it. Town houses, buildings and scenes in the app use the board's pixel art and its meaning (a lit window means that cat is home). When checking a screenshot, compare it side by side with its board screen, not just for layout.
