# Art direction (animation-director method)

**Why 0.1.0 felt flat:** stiff one-piece limbs, cars that slid like boxes, a still sky and near silence.

**Director's brief:** Late afternoon in a busy Lusaka district. Warm low sun, patched tarmac, a hazy skyline,
people who breathe, wave and dance, cars that lean on their springs, dust off the tyres and a city that hums.

| Layer | Decision | In the game (0.2.0) |
|---|---|---|
| Light | Golden hour, long warm shadows | Day/night cycle, filmic tone mapping, head and brake lights |
| Texture | Worn tarmac, red earth, painted walls | Road patches over flat colour materials |
| Depth | Street furniture, buildings, hazy far city | Outer skyline in fog, clouds overhead |
| Motion | Weighty people and cars, reactive camera | Knees and elbows, run lean, landing squat, three dances, waving, body roll, speed lens |
| Effects | Dust, smoke, birds | Sprint dust, tyre smoke, damage smoke, birds, crash shake |
| Sound | Feet, tyres, engine, city hum | Synthesised steps, skid, engine and ambience; no music yet |

## Prompt for concept images or video
Third-person game footage of a fictional Lusaka street at golden hour, warm sun low from the left casting long
shadows across patched tarmac and red-earth verges. Purple jacarandas in the foreground, blue-and-white minibuses
in the midground, a tall concrete office tower fading into haze behind. Three young performers walk toward the
camera in bright streetwear, then break into a synchronised dance as a small crowd waves. Dust lifts from their
shoes, a pickup leans through the corner, birds wheel overhead. Camera at chest height, 28 mm lens, slow push-in
with slight handheld drift. Sound: engines, minibus horns, footsteps, crowd chatter.

**Variation:** the same street after rain at night, with wet reflections, headlights and neon shop signs.

## Score for 0.3.0
| Layer | Before | Target | Main changes |
|---|---|---|---|
| Light | Flat night, plain sunset | Purple dusk, glowing city | Lit windows, neon, glow, bounce fill |
| Texture | Bare boxes, matte cars | Lived-in shop streets, shiny paint | Awnings, rooftop units, gloss paint |
| Depth | Thin roadside | Layered street | Palms, far towers, fog |
| Motion | Stiff turns and lean | Weight and flow | Spring suspension, curved traffic, crowd steering, speed lines |
| Effects | Dry dead night | Lively sky and street | Faked reflections, helicopter, police lights |
| Sound | Effects only | Switchable | Unchanged apart from a layer switch |

Switch each layer under **Settings, Art layers** to see what it adds. Character animation stays on with Motion off.

## The ten terms from the Instagram prompt video
| Term | How it is done here (Compatibility renderer, for phones) |
|---|---|
| Modular buildings | Code-built blocks with windows, awnings and roof units |
| Global illumination | Imitated with a fill light and warm ambient colour |
| Clear coat | Imitated with metallic, low-roughness paint |
| Spring suspension | Damped spring on the car body |
| Spline traffic | Lane loops with Bezier corners |
| Crowd steering | Walkers push apart and avoid the player |
| Day-night cycle | Sky, sun and lights follow the clock |
| Emissive maps | Emissive window and neon meshes |
| Screen space reflections | Not available; painted glow streaks on the road |
| Motion blur | Not built; speed lines and wider lens |
