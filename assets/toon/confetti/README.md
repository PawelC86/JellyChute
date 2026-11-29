# Podium cosmetic confetti

The tournament winner's jelly and equipped parachute supply one confetti motif. The original paper confetti remains. The themed particles draw behind podium actors and UI, use 22–34px display sizes, and never consume gameplay RNG.

All runtime PNGs are 64x64 RGBA with transparent margins. High-resolution generated originals are archived under work/source-art/confetti, outside the game export. Rebuild compact sprites with python work/prepare_confetti.py. generation-prompts.json records every built-in image_gen prompt; sizes.json records runtime asset sizes.

| Jelly | Motif |
| --- | --- |
| Star | Pink star |
| Mango | Mango wedge |
| Bubbles | Purple bubble |
| Pickle | Pickle slice |
| Sir Pounce | Toy mouse |
| Barkley | Dog bone |
| Toasty | Flame |
| 2 Chainz, No Bones | Diamond dollar sign |
| Buzzbert | Honeycomb |
| Sir Sparkles | Pastel rainbow |
| Wobblebot | Metal gear |
| Booberry | Little ghost |
| Chef Wobble | Chef toque |

| Parachute | Motif |
| --- | --- |
| Starfall | Golden shooting star |
| Sunny Side | Sun |
| Cloud Nine | Cloud |
| Pickle Express (formerly Checkmate, same persistent ID 3) | Whole pickle |
| Emergency Underpants | Underpants |
| Holy Cow! | Cow-pattern milk carton |
| Royal Flush | Toilet-paper roll |
| Flying Breakfast | Fried egg |
| Definitely Safe | Stitched patch |
| Disco Drop | Disco ball |
| Bling Bling | Gold bar |
| Purrfect Landing | Golden ginger cat face |
| Woof Woof | Paw-shaped dog biscuit |

Validation: work/confetti-check.gd checks all 26 textures, the renamed chute and RNG isolation, and captures all 13 motif pairs plus 2 Chainz + Royal Flush. Screenshots are work/confetti-podium-00.png through -13.png.
