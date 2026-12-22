# Painted art for Glyphwake

The bot always has a built-in painted-3D dragonfly (glue/dragonfly.js). If you add your own pictures here, it uses them instead.

## File names
`dragonfly_<stage>_<mood>.png`

- stage: 0 water nymph, 1 fledgling, 2 dragonfly, 3 elder dragonfly
- mood: calm, happy, sleepy, stormy, rainy, lonely

Example: `dragonfly_2_happy.png`. Square PNG, under 10 MB (Telegram's photo limit).

If the exact file is missing the bot tries: same stage calm, then stage 2 for the mood, then stage 2 calm, then the built-in renderer. You only need `dragonfly_2_calm.png` to start.

## Prompt template for any image generator
A friendly cute dragonfly mascot called Glyphwake, front view, centered, [STAGE], [MOOD]. Big glossy anime eyes with large highlights, round fluffy body, four translucent iridescent wings with small glowing golden dots, lantern glow at the tail tip. Disney-Pixar 3D rendering meets anime shading meets oil painting brushwork, visible brush strokes and canvas texture, warm key light, cool violet shadows, soft rim light. Deep indigo night background with bokeh and tiny stars. Square, no text.

Stage hints: nymph = wingless, round and green-brown; fledgling = tiny folded wings; elder = golden halo above the head.
Mood hints: happy = golden, big smile; sleepy = half-closed eyes, moon; stormy = violet, frowning brows; rainy = blue-grey with rain; lonely = dim, drooping wings, sad brows.

Upload from your phone: GitHub app > repository > art > Add file > Upload files.
