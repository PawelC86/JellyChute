# JellyChute: Freefall Racers

Portrait 2D Android MVP for Godot 4.7, Compatibility renderer. Open project.godot and press F5. Bundled assets; no plugins required. APK/AAB are not built.

## Play
Four racers jump after 3, 2, 1, GO. Pink is the player. Tap once to open the parachute; desktop click also works. Safe landing requires at most 2.5 m/s. Three rounds score 10/7/4/2 for safe finishers, zero for crashes; final round order breaks tournament ties. Wins and best safe time persist in encrypted user://records.dat.

## Active art direction
The active reference is assets/toon/style-reference.png, the bold inked cartoon supplied by the user. toon_art.gd draws saturated characters with dark plum outlines, patterned parachutes, hand-painted countryside and matching yellow/cream UI. This supersedes the previous Paper Sky direction; assets/paper and paper_art.gd are retained as inactive source material.

assets/toon/actors.png contains four torsos, four patterned canopies, arms and boots. props.png contains clouds, bird, four landing pads and blank UI pieces. landscape.png is the transparent painted countryside. sky.png is an independent full-screen painted background, drawn once without tiling. No scene fragment from the reference image is tiled as sky. generation-prompts.txt records the built-in image_gen prompts.

## Motion and scale
The resting jelly is 1 metre tall, about 63 canvas pixels. This conversion is shared by the camera, foreground objects and altitude ruler. Jump height is 120m, arcade gravity 6 m/s², terminal speed 12 m/s, final chute descent 2 m/s. Freefall reaches the green 16–21m deployment band in 2–4 seconds. All racers share the randomized starting height. Clouds use parallax; birds occupy fixed world heights. Scarves and arms react to speed. A crash flattens the body, restores it in about 1.1 seconds, and leaves dizzy eyes and orbiting stars. The sole remains anchored to the landing surface.

Faces change during gameplay: excitement after takeoff, confidence during freefall, concern and panic near the ground, surprise during chute inflation, relief after inflation, joy on safe landing, dizziness after a failed landing. Blinks and moving pupils add motion between expression changes.

## Validation
Godot 4.7.2 headless simulation checks countdown, scale, complete tournaments, scores, restart, crash recovery and all expression transitions. work/capture.gd renders portrait game previews with the real renderer. Run locally:

    godot --headless --path . --script res://work/smoke.gd --quit-after 5

Device touch and Android performance remain for manual testing. This task does not build Android packages.

## Branding and landing polish
assets/toon/logo.png is the transparent illustrated JellyChute: Freefall Racers wordmark. menu-frame.png provides tree/flower corner framing. The main menu combines the logo, animated parachutists, drifting clouds, painted scenery, record cards and a large start button. Standard gameplay HUD geometry is restored when a tournament starts.

Safe landed racers use the landed expression: both eyes stay open instead of holding the airborne victory squint. Hard landings emit ten expanding, drifting dust puffs anchored to the world ground plane; safe landings do not emit dust. Puffs fade out after about a second. Star effects and dizzy expressions remain separate. Simulation tests cover open landed eyes across blink timings, dust emission/fade state and menu-to-race UI reset.

## Race HUD and finish reactions
The gameplay HUD separates the round/time/live-position header from the altitude/speed telemetry and thumb control. Context messages distinguish approaching ground, chute inflation, glide and landing. The action button locks after deployment and changes to a clear safe/crash landing state. Countdown uses a large central number. Native results labels are restored on results/podium screens.

Landed safe racers react to their actual place: champion raises both arms and wears a crown; runner-up claps; third wipes the forehead with a relieved smile; fourth slouches with downcast pupils and a frown. Eyes remain open for all landed reactions. Crashes preserve dizzy eyes, stars and dust instead of a victory reaction. Each place is recomputed from the classified order, so crashes are not treated as successful winners. On the final podium, reactions follow tournament points and the final-round tiebreak. The final landing has a 2.2-second reaction window before results.

The sky dock replaces the plane with candy-coloured planks, pennants and a CERTIFIED BAD IDEA sign. The altitude gauge highlights the green deployment band and the button calls out PULL NOW. Round results and the tournament finale use animated confetti, illustrated podiums and a compact honour roll.

Flight racers use 0.9 scale and lanes at x=151/251/351/451, leaving a dedicated left gutter for the altitude gauge. The same lane positions drive pads, platform markings, dust and landing particles. Podium jellies perform a victory bounce, exaggerated clapping/bowing and a wobbly balancing routine, with alternating comic speech bubbles.

Character identities persist in menu, flight, landings and podium: pink is a winking show-off with a swept blond quiff and lopsided grin; Mango laughs with buck teeth, freckles and wonky forehead goggles; Bubbles wears a beret, monocle and bow tie with an aristocratic smirk; Pickle has sleepy eyes, a tiny moustache and a swaying sprout. Fear, deployment surprise and crash dizziness still override their relaxed expressions.

Actor sprites use individually measured atlas regions rather than equal-width columns. All four canopies retain their complete outer scallops without strips from neighbouring parachutes.

The flight HUD has no numeric altitude/speed panel or world ruler. Deployment timing is communicated only by the left altitude bar, its green band and attached marker; the action button has a fixed label and there are no screen-edge timing flashes. Sound effects default to enabled and can be disabled in Options; the preference persists in encrypted progress.

Jump countdown uses colour-coded elastic number badges, a draining beat ring, expanding ripples, comic captions and three progress dots. The GO badge bursts outward and fades during takeoff. Timing remains exactly three seconds.

Pickle now wears a three-blade propeller beanie. Rotor phase is integrated continuously from descent speed, accelerating in freefall and easing down after chute deployment and landing.

On first launch, choose STAR, MANGO, BUBBLES or PICKLE using the four menu buttons before starting. Selection is saved and can be changed from the main menu. The selected jelly is the central menu hero and always occupies player slot zero (the left race lane). At each tournament start, rival jellies and canopies are sampled independently without replacement from owned items, excluding the player selections; the roster stays fixed across all three rounds. Accessories, pad, UI colour and name follow each jelly identity. The menu uses separate logo, hero, selection and record bands to prevent art/text overlaps.

Bubbles’ beret has a fitted band overlapping the upper head, with its crown seated lower. Pink’s headband is replaced by an outlined blond quiff with highlights and swept strands.

A MENU button in the upper-right corner returns from countdown, race, landing reactions, round results and the final podium. Escape does the same on desktop. Returning abandons the current tournament and resets transient race state while retaining character selection and saved records. The button is hidden on the main menu.

Each new tournament shuffles three opponent difficulties exactly once: CHILL JELLIES, WOBBLE PROS and JELLY ACES. The order stays fixed for its three rounds. Base rival ranges are 18.6–20m, 17–18.6m and 16–17m, before skill, tournament-form and spacing adjustments, using the same flight physics as the player. Starting altitude remains independently randomized for a 2–4 second freefall to the green band.

Character selection is a two-arrow carousel with wraparound, colour dots and an animated sliding/bouncing hero. Left/Right keys also browse. CONFIRM & JUMP is the only bottom button; it saves the previewed character and starts a new tournament. Browsing alone does not overwrite the saved preference.

Main action buttons share flat candy colours with plum borders and shadows. Menu and flight helper copy is a non-interactive child label inset at the bottom of the button; the main title sits above it. No helper text is drawn below the button.

Star’s blond quiff and its highlight strands flutter with descent speed, with roots fixed to the head. Rival difficulty is tighter: base deployments at 18.6–20m, 17–18.6m and 16–17m. Each round adds shared random form (±0.7m) and each rival adds individual variation (±0.3m), clamped to 15.5–21m. Targets remain fixed throughout the jump. Difficulty bands can overlap while their average skill remains ordered.

Podium bubbles draw from 30 place-specific jokes and 12 character-specific jokes, rotating speakers every 2.8 seconds with a short pause. A place never repeats its previous line immediately. Dialogue uses independent randomness so reading the results does not change race difficulty or starting heights.

Round and tournament leaderboards use separate aligned rows, medal place markers, character portraits, player-coloured highlighting and explicit time/points headings. Countdown captions sit below the number inside a compact badge at y=263–292, with progress dots at y=307 above character accessories.

CREDITS on the main menu shows the spendable wallet. Each completed three-round tournament pays the sum of safe-round placement points once: 10/7/4/2 per round, zero for a crash. No credits or lifetime career points are paid during the first two rounds or for an abandoned tournament. Spending credits does not reduce lifetime career points. Old saves initialize the wallet from accumulated career points; a previously confirmed premium character is retained during migration.

Progress uses Godot ConfigFile AES-256 encrypted saves at user://records.dat. Writes go to an encrypted temporary file, are verified by decryption, then replace the previous save. Existing user://records.cfg data is migrated automatically and plaintext is removed only after successful replacement. Unreadable saves are preserved and automatic overwrites are blocked. The application-held password protects against casual inspection/editing; it is not a server-side anti-cheat boundary. Tests and preview captures preserve both legacy and encrypted user files.

Safe landings briefly trigger an exaggerated chest-out, hands-on-hips proud pose with sparkles. The podium cycles through a runner-up standing on tiptoe toward the winner, the winner leaning defensively, third place nibbling a bronze medal, and a crown slipping over the winner’s eyes. Platform signs rotate among twelve absurd safety notices with no immediate repeats. These are cosmetic and do not alter flight physics or scores.

The altitude gauge is a continuous green→orange→red gradient with no tick marks or numeric labels. Opening in solid red always fails, regardless of descent speed. Player physics and the gauge remain independent of difficulty.

Adaptive profile v2 keeps the last 12 performance scores, a slower long-term estimate and a crash streak. Safe landings are scored by timing precision (45%), placement (30%) and successful landing (25%). More recent results carry greater weight; the target combines recent form (70%) and long-term skill (30%). After the initial nine-round calibration described below, difficulty rises by at most 0.05 per landing; an isolated loss lowers it by at most 0.035, while consecutive crashes allow relief of up to 0.08 per landing. Original opponent plans are sampled at round start; early-player reactions described below affect live opening targets only, retaining the three shuffled difficulty tiers and fixed player physics.

Each player landing updates and saves the profile immediately, once per round, before the results screen. Abandoning the tournament retains this learning but awards no tournament credits. Pause and desktop close also save progress. All persistent gameplay data (profile/history, records, wallet, ownership and confirmed selections) shares the AES-256 encrypted records.dat file. Temporary saves are encrypted before verification and replacement. Older encrypted profiles retain learned skill; plaintext legacy records are removed only after verified encrypted replacement, including cleanup retries on future launches.

Validation: work/adaptive-v2-check.gd checks adaptation limits, loss streaks, recovery, bounded history, encrypted roundtrips, legacy cleanup, immediate landing persistence, duplicate-result protection and encrypted temporary files after replacement failure.
The tournament champion holds a gold two-handled trophy in the right hand. The cup is anchored to the arm’s animated grip and follows the winner’s bounce; round-result podiums do not award the tournament trophy.

Three seconds after the first landing (safe or crash), the camera slides to ground over 1.6 seconds and holds for 2 seconds. Airborne racers keep flying outside the finish-line camera and are not teleported to the ground. Remaining classification is resolved with identical physics after this live view, before the results screen. The deadline resets each round.

The project and Google Play icon is assets/icons/google-play.png: enlarged Mango without parachute on a full opaque turquoise square, 512x512 RGBA, sRGB, under 1MB. application/config/icon points to this asset. Separate transparent Mango foreground: assets/icons/android-foreground.png.

The menu has separate upper arrows for four parachute designs and lower arrows for four jellies. Up/down changes the chute; left/right changes the jelly. CONFIRM & JUMP saves both choices together in the encrypted settings. Old saves default the chute to the saved character color. The chosen chute is used in the menu and flight; rivals retain their own canopies.

Normal completed rounds go to results 0.8 seconds after all racers land, without waiting for the first-landing deadline. The 1.6-second camera descent and 2-second ground hold apply only when the camera actually has to scroll down to the finish line.

## Additional jelly collection

Nine additional painted jellies extend the original four: Sir Pounce (cat), Barkley (dog), Toasty (dragon), 2 CHAINZ, NO BONES (bling rapper), Buzzbert (bee), Sir Sparkles (unicorn), Wobblebot (robot), Booberry (ghost), and Chef Wobble (chef). Owned characters can be previewed and confirmed in the existing character carousel; four unique racers still participate in each race. New selections persist with the existing encrypted progress format. Parachutes are selected independently; the four original canopies are free and nine additional cosmetics are available in the shop.

The Jellies shop tab displays the nine new characters in three columns and three rows. Locked characters are dimmed and marked with a lock. Purchase buttons show 200/300/500-credit prices, then EQUIP or EQUIPPED after ownership. Cat, dog, rapper and unicorn cost 500; dragon and robot cost 300; bee, ghost and chef cost 200. Purchases validate funds and ownership and roll back if saving fails. Android test interstitial ads are integrated. `assets/toon/collection/README.md` documents asset layout and optimization. `work/capture-collection.gd` verifies and captures all new characters in the menu, freefall, open-chute and crash states plus shop/podium views. Local source art and capture outputs are excluded from Git and Godot resource scanning.

`work/economy-check.gd` verifies wallet migration, prices, purchase/equip states, insufficient funds, save rollback, locked carousel filtering, complete-tournament-only rewards, zero rewards for crashes, persistence and duplicate payout protection.

## Purchasable parachutes

The Parachutes shop tab contains Emergency Underpants, Holy Cow! and Flying Breakfast for 150 credits; Royal Flush, Definitely Safe, Disco Drop, Purrfect Landing and Woof Woof for 200; Bling Bling for 500. These are cosmetic canopies with unchanged flight physics. Each is a compact transparent painted PNG, maximum 384 x 256, documented in assets/toon/chutes/README.md.

Owned parachutes persist separately from owned jellies. Both shops use BUY, EQUIP and EQUIPPED; successful purchases appear in the respective main-menu arrow selector, while locked items are skipped. Equipping in a shop saves immediately; browsing on the main menu saves only on CONFIRM & JUMP. Existing saves retain all four free canopies. work/chute-check.gd verifies purchases, insufficient funds, save rollback, fresh-instance reload, main-menu selection of purchased jellies and all nine parachutes, plus in-flight rendering and shop states.

## Branded boot splash

The engine boot splash uses assets/toon/boot-splash.png: the selected cream illustration with the JellyChute logo and the four jellies packing parachutes. The opaque PNG is downsampled to 800 x 1279 and uses lossless compression. Boot stretch mode Keep preserves the full illustration and its proportions; linear filtering is enabled. Uncovered screen areas use the sampled cream #fdf3db background. The engine default Godot image is replaced; no extra scene or artificial startup delay is added. Full-resolution source remains in the ignored splash-proposals preview folder. work/capture-boot-splash.gd validates the configured image and captures portrait, tall-phone and wider-screen layouts.

## Tournament pacing and adaptive profile v3

The persistent 12-landing profile still updates and saves once on each player landing. A struggle streak now also counts safe finishes in third/fourth place, so repeated losses soften opponents even without crashes. Both crash and struggle streaks persist in the encrypted save; older profiles default struggle streak to the existing crash streak.

Each tournament also tracks landing outcomes. After one weak jump (crash or third/fourth), opponents open 1m earlier; after one excellent jump (safe top-two, performance >= 0.72), they open only 0.2m later. Two consecutive weak jumps increase relief to 2.5m; two excellent jumps increase the challenge to just 0.65m. Other mixed outcomes use only the latest jump. These offsets combine with the saved skill profile before sampling the next round, never during a running jump.

For these two-outcome finales, shared randomness drops from +/-0.7m to +/-0.35m and individual variation from +/-0.3m to +/-0.18m. Final opponent plans are anchored to the original second-round average: relief moves opening 0.8–2.5m earlier, while challenge moves it only 0.25–0.7m later. This prevents shuffled difficulty tiers from cancelling relief or creating a large final spike. The pre-spacing plans retain the safe floor and 24m ceiling. The subsequent spacing pass described below may move individual openings up to 27m, preserving the average except where the safe floor requires extra room. The player's physics, gauge, scoring and rewards are unchanged.

Tournament form clears on restart/abandonment, while the encrypted long-term profile remains. The tournament is not resumed after app restart. Validation: work/tournament-adaptation-check.gd exercises all six tier orders with crashes, safe fourth places and excellent results, immediate second-round adaptation, bounded finale pacing, safe rival landings at 30/60/120 FPS, encrypted reload and reset behavior.
## Android export profiles

export_presets.cfg contains Android APK - test (builds/JellyChute-test.apk) and Android AAB - Google Play (builds/JellyChute-0.1.0.aab), adapted from alchemiQ. Both use com.pcplay.jellychute, display name JellyChute, version 0.1.0/code 1, ARM64, minimum SDK 24 and target SDK 36. They use the current google-play.png icon with a plum adaptive background and retain portrait orientation from project.godot. The game currently needs no network permissions.

The matching Godot 4.7.2 Android Gradle template is installed locally under android/build (ignored by Git). On a fresh checkout, install the matching Android build template from Godot before exporting. Work previews, icon proposals and development files are excluded from exports. Export credentials stay ignored; no alchemiQ signing secrets or plugins were copied.

For a test APK, choose Android APK - test and export with debug enabled. For Google Play, choose Android AAB - Google Play, configure the release keystore and credentials in Godot, and export with debug disabled. Android SDK/JDK settings are machine-local. Release exports require signing credentials; increase version/code for subsequent store uploads. No APK or AAB was built while preparing these profiles.
## Google Play flexible updates

Android uses Play app-update 2.1.0. After installing/replacing the matching Godot Android build template, run `powershell -ExecutionPolicy Bypass -File android/updates/install.ps1` before exporting either Android preset. This idempotently wires the tracked Java plugin, dependency and plugin metadata into the generated template. No signing credentials are changed.

The plugin checks at startup and on resume. Consent is offered once per process, only in the menu; Google Play downloads in the background. A downloaded update displays the restart dialog in the menu, never during a tournament. LATER defers it until the next launch. Restart first flushes the encrypted save; save errors block restart, and Play completion errors allow retry. Non-Android/offline/non-Play installations remain playable.

End-to-end verification requires a Play-installed build, the same application ID/signing identity and a higher versionCode available to the tester through Google Play. Use an internal test track or internal app sharing. A desktop screenshot uses a fake downloaded state, not a real Play download.

Validation: update-state/UI checks passed (work/app-updates-check.gd), Android Java compilation passed, and the debug APK exported with plugin class and manifest registration verified. The general smoke test reports a chute-selection assertion at work/smoke.gd:658; the same failure was reproduced with the update integration removed from an in-memory baseline script.

## Responsive portrait layout

The viewport uses canvas_items + expand. responsive_layout.gd computes a uniformly scaled 540x960 gameplay reference inside the current Android display safe area. Additional height anchors the menu logo and race header upward and action controls/credits downward; the world and physics retain their original metre/pixel mapping. Wider portrait displays add scenery at the sides. Sky fills the complete viewport and scenic landscapes preserve their aspect ratio while covering the bottom. Runtime resize/resume recomputes the layout. The update overlay remains full-screen and its card is centered inside the safe area.

Validation: work/responsive-check.gd captures menu, both shop tabs, countdown, landing, results, podium and update dialog at 16:9, 19.5:9, 20:9, 21:9 and portrait 3:4. It checks painted corners, action bounds, actual mouse hit targets after resize and synthetic cutout/navigation insets. Android safe-area behavior still needs a physical-device check. During this validation, shop portrait rendering was corrected to avoid reading gameplay state from a portrait drawing node.

Godot resolution reference: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html

## Google Play in-app reviews

Uses the native unmodified Google Play review card (review 2.0.2). The same android/updates/install.ps1 wires both updates and reviews into a fresh Godot Android template.

First eligibility requires 3 consecutive completed tournament wins. Only a settled podium (4 seconds), after at least 60 seconds in the current process, is eligible. A non-winning completed tournament resets the streak; abandoning an unfinished tournament does not count as a completed result. Purchases and predicted star ratings are never used. Preparing a review is asynchronous and expires after 10 seconds; leaving the podium or backgrounding cancels the pending request. Updates take priority. The game pauses only while the native review flow is active and resumes on completion.

After the first launch attempt, wait at least 30 days. After the second and subsequent attempts, wait at least 60 days from the latest attempt. Each launch resets the win streak, so another series of 3 wins is required. There is at most one preparation per process; there is no lifetime attempt cap. Preparation errors back off for 24 hours. Persist the attempt and cleared streak before calling Play; a save error prevents launch and rolls back those fields. Tournament totals and streak updates are saved atomically with tournament rewards, exactly once. Counters/cooldowns live in the existing encrypted save. App updates retain them; clearing app data resets them. Old saves start at zero wins for this mechanism.

Play may suppress the card due to its own quota and does not report whether a rating was submitted. Completion is not treated as a submitted review. No custom pre-prompt, incentives, rating filter or forced store redirect is used. End-to-end testing needs a Play installation/internal test setup; local checks use a fake bridge.

References: https://developer.android.com/guide/playcore/in-app-review and https://developer.android.com/guide/playcore/in-app-review/kotlin-java

Review validation: work/app-reviews-check.gd covers 3-win eligibility, loss reset, exact 30/60-day thresholds, backward-clock suppression, saved cooldown reload, exactly-once tournament settlement, failed-save rollback, stale preparation cancellation, timeout backoff, update/background guards and pause/resume with a fake Play bridge. Native Java compilation passed. The review-feature APK export was cancelled at the user request. Create APK/AAB only when explicitly requested. The real Play review card and quota require Play-based device testing.

## 2 CHAINZ, NO BONES

Character ID 7 replaces the former ninja, preserving existing ownership and saved selections. Built-in image_gen produced assets/toon/collection/bling.png: purple blank-faced body, separately seated cap, bracelet arm and double gold necklace. Runtime eyes/mouth remain animated in every game state. The cap is scaled to 66x35 logical units, with a closed front band and no visible interior/rear lower rim and its underside is embedded in the scalp, sharing the body transform. The primary purple also drives its landing pad. Prompt: work/bling-prompt.txt.

Price: 500 credits. CHARACTER_SHOP_ORDER places ID 7 at row 3, column 2; card drawings, clipped portraits and purchase hit areas all use that order, while save IDs remain stable. The shop name is split across two readable lines. work/bling-check.gd verifies insufficient funds, purchase/equip, bottom-center button, persistent ID/ownership and captures menu, flight, landing and podium. The economy regression check also passes. No APK/AAB export was performed.


## Rival pacing and initial calibration (November 2026)

- The first nine learned landings calibrate faster: maximum upward skill changes per landing are 0.16, 0.11 and 0.075 in successive groups of three; downward changes have 15% more room. Recent performance carries 90% weight during calibration, and the long-term estimate updates at 30%. After nine landings, the previous conservative learning limits and 70/30 weighting resume. Existing profiles retain their progress; abandoning a tournament does not restart calibration. The skill-to-opening adjustment spans +3.5m to -3.5m, with the same physics and safe floor.
- Normal rival openings use randomized lane order around the planned mean with 1.8–2.6m between adjacent thresholds (about 0.15–0.22s at terminal speed). In 8% of rounds a tighter 0.15–0.55m spacing creates an occasional close pack. Safety takes precedence over preserving the mean.
- Rival opening thresholds are fixed before the jump. Player deployment never advances them, including early pulls below the former 35m cutoff. Rivals keep falling until their individual planned opening or missed-pull threshold. This avoids synchronized slow glides after a player mistake.
- Original thresholds and predicted finish times remain cached for finale balancing and validation. Skill and tournament form learn from the actual independent race results; difficulty changes apply to later rounds, not the current flight.
- Eyes have independent per-character phases and per-round seeds: left wink, right wink, both eyes shut, double blink or open eyes. Rendering does not consume gameplay randomness, and landed/podium expressions retain their open eyes.

Validation: `work/rival-pacing-check.gd` covers complete/partial cosmetic collections, player exclusions, stable tournament rosters, close-pack frequency over 500 rounds, 216 paired early/normal/no-input races at 30/60/120 FPS across all difficulty tiers and skill extremes, identical rival deployment/landing trajectories, safe landings, immutable plans, initial calibration and eye variants. Existing smoke, adaptive persistence and tournament adaptation checks also apply. No Android export is needed for these checks.

## AdMob test interstitials
Run android/updates/install.ps1 after installing the Godot Android template; it also wires android/ads/ads.gradle and the native plugin. SDK: play-services-ads 25.5.0. Both export profiles enable Internet. Only Google's sample app ID and interstitial unit are configured, including release exports; no real ads or revenue. Before production, configure your own IDs and the required consent flow before SDK initialization.

Solo-only schedule: first-ever ad after 5 completed tournaments across restarts. Once shown, each cold launch resets the session schedule: first after 3, second after 5 more, subsequent after 5/6/8 (activity below 10 / below 25 / at least 25 tournaments per day). Activity is 60% of the 3-day average plus 40% of the 14-day average, fixed at session start; first 3 days use 5. Hourly UTC buckets retain 336 hours; missing days count zero, pre-install days are excluded. Minimum 180 seconds of countdown/race/landing gameplay between shown ads survives restarts. Maximum 6 shown ads in rolling 24 hours. Background, menus and results do not count. No initial time gate.

Both modes share the same activity, introduction and session counters: one completed two-player tournament counts exactly once, just like one solo tournament. Three consecutive completed two-player tournaments make an interstitial due, including the first ad, and this sequence resets after an actual interstitial impression or a rewarded impression. Playing a solo tournament breaks the two-player streak, but an already-due ad remains pending until shown. The 180-second gameplay cooldown and six-impression daily cap still apply. The two-player tournament saves its 30-credit reward and advertising counters atomically, then shows any ready eligible interstitial before opening its podium. Unavailable or failed ads never block the podium and never consume an impression. Reward save failures roll back the completed-tournament counters as well as the wallet. `work/duel-ad-flow-check.gd` and `work/ad-policy-check.gd` verify this flow and the unchanged solo schedule.


Results and rewards are saved before the native ad is requested, after the final landing animation and before final-round result controls become usable. Failed/unloaded ads never delay results or appear later; retry only at the next tournament end. Successful native show callbacks advance the schedule; no ad debt. Desktop runs without the Android singleton. Returning from background keeps the session. APK/AAB exports are intentionally not part of validation.

Editor mock: desktop runs from the Godot editor show a clearly marked fullscreen placeholder at the same policy checkpoints. Close returns to results; it counts as a shown ad and persists the same limits. Disabled for headless tests and non-editor exports. Set jellychute/ads/editor_mock=false to disable. Android always uses the native SDK.

## Optional 500-credit rewarded offer
Menu TV appears after 2 lifetime completed tournaments, only when the ad is ready. The transparent imagegen TV sprite is assets/toon/rewards/reward-tv.png; +500 consists of four runtime labels with a left-to-right 120% scale wave, first after 4 seconds of visible menu time, then every 12–16 seconds. The TV floats by ±1.8 pixels and rocks by ±1.2 degrees; leaving and re-entering the menu preserves the animation timer. Offer confirmation states the reward and permits skipping before the ad starts.
Uses RewardedInterstitialAd (not RewardedAd), Google test unit ca-app-pub-3940256099942544/5354046379. Reward is 500 game credits, independent of demo RewardItem amount. At most 2 earned rewards per rolling 24h; next offer also requires 30 wall-clock minutes and 3 additional completed tournaments. Not now hides it until one more tournament. Early close/failure grants nothing and consumes no claim. Limits and reward IDs persist in encrypted progress. Android keeps an earned reward ID in a native durable outbox until the wallet atomically saves and acknowledges it; replay is idempotent. Rewarded shows protect from forced interstitials for 300 active gameplay seconds and restart their tournament gap.
Editor mock uses the same flow and policy, with Complete ad +500 and Close early/no reward buttons. Headless tests can explicitly inject it. No Android packages exported for this change.
Art prompt (built-in imagegen): isolated turquoise cartoon retro TV with gold antenna tips, cream play screen, star coin, blank gold bottom capsule for runtime +500; thick burgundy outlines, painterly JellyChute style, true transparent background, no text.

## Options
The main-menu gear opens a modal with Sound (default ON), Vibration (default OFF), and Privacy Policy as the last bottom action. Preferences save immediately with rollback on save failure. Sound affects game SFX, not SDK ad audio; handheld vibration is used only for player deployment and landing on supported mobile devices. Both Android profiles enable VIBRATE. Privacy Policy is bundled in assets/legal/privacy-policy.txt and displayed offline in a scrollable in-game reader. Back/Escape returns to Options, then the menu. Existing encrypted and legacy saves default to Sound ON/Vibration OFF.

Options styling uses six generated transparent painted assets in assets/toon/options: a jelly/parachute/cloud header, speaker icon, vibrating-phone icon, gold ON capsule, mint OFF capsule and cream privacy button with a lock. Runtime labels stay sharp; PNG padding is trimmed only in memory and cached. Privacy Policy retains its existing layout and supports explicit finger dragging through InputEventScreenTouch/ScreenDrag, mapped through the UI transform. Text selection is disabled for a touch gesture to avoid competing with scrolling. work/options-check.gd uses isolated options-test-records files, verifies both swipe directions through viewport input, and checks safe-area bounds.

OPTIONS and JELLY SHOP use generated gold logo-style wordmarks in assets/toon/headings (text only; prompts.txt records the imagegen prompts). The TV offer includes Mango's actual default canopy and ropes; the taller click target contains the whole assembly and retains gentle motion. Reward confirmation reuses options_frame.gd for its gold rim. Game-created buttons override the default gray focus rectangle, including the main action, rewarded confirmation and editor ad mocks. Checks assert explicit focus styling throughout the live button tree.

### Affordable-shop invitation
shop_nudge.gd shows a small right-edge mascot and speech bubble only on the unpaused main menu when credits cover at least one unowned jelly or parachute. It sits above the shop icon, using extra vertical space on taller phones. The sprite screen-edge line is anchored to the physical viewport boundary and clipped there; the smaller 116-unit bubble remains within safe-area bounds. Clicking opens the shop, choosing Parachutes if only a chute is affordable.

Before the first shop visit, captions come from SPEND YOUR CREDITS! and GOT CREDITS? LET’S SHOP! After visiting, the five approved captions are eligible. A separate cosmetic RNG chooses one of three sprites and one caption on menu entry or when a purchase first becomes affordable; captions never cycle while being read. The saved settings/has_visited_shop flag records any shop entry; legacy saves with premium ownership count as having visited. The icon starts a 0.9-second animation after 1.5 visible seconds, then every 4–7 seconds: up to 16 degrees of wobble, 14% scaling, 5-unit horizontal movement and an 8-unit hop. It resets to its base transform outside the unpaused affordable menu.

Three optimized lossless PNGs in assets/toon/shop-nudge total about 186 KiB on disk and 0.68 MiB of RGBA pixels; maximum edge 256px and no mipmaps. Five generated transparent bubble PNGs include their text; there are no runtime speech labels or drawn bubble shapes. Bubble assets are also at most 256px wide, with no mipmaps. Source prompts and asset details are in that folder's README. work/shop-nudge-check.gd exercises eligibility, first-visit persistence, all five PNG captions and three sprites, stronger shake timing, pause, safe areas and overlap at six aspect ratios.


## Two players on one phone

The top-right menu button switches between the original solo tournament and local two-player play. Both players choose a jelly and parachute from the same owned collection. Confirm PLAYER 1, configure PLAYER 2, then start. Each attempt waits on the launch platform for **I’M READY!** before the countdown, allowing the phone to change hands without an extra screen. Landing results stay visible for 3 seconds after a solo attempt and 3 seconds after both racers land in a replay attempt. The game then goes directly to the next launch platform, or to the final podium when a player reaches three round wins; there is no separate per-jump summary screen.

A local tournament runs until one player wins three rounds. Each round contains exactly two attempts, one per player. The first tournament starter is random; subsequent two-player tournaments alternate the starter, stored in the encrypted save at tournament start (including abandoned tournaments). Failed saves prevent starting and allow retry. Starting order alternates between rounds. Rounds 1–2 share one starting height; later rounds share a second, longer height. The first player jumps alone; the second races the first player's recorded deployment using fixed 120 Hz physics.

Each round awards one win to the faster safe landing, or to the only safe finisher. Equal displayed times and two crashes award no wins; play continues until three wins, so draws can extend the match beyond five rounds. The HUD shows round, jump out of two, and the win score toward three. The podium shows round wins. Completing the tournament awards **30 credits once** to the shared wallet. Failed reward saves roll back the wallet and offer retry. Local play does not train solo opponents or change solo best-time/win records.

Validation: `work/duel-first-three-check.gd` covers two attempts per round, draws, 3:0 and 2:3 finishes, persisted alternating starters, and duplicate payout protection. `work/duel-ad-flow-check.gd` covers advertising, reward save rollback and retry. The older `work/local-duel-check.gd` contains legacy four-round expectations.


Advertising time and completion thresholds are shared across mode switches. A duo completion can satisfy a nearly-due solo advertisement even when it is only the first duo tournament in the streak. Gameplay cooldown time from countdown, freefall and landing in either mode accumulates in the same persisted counter; waiting on the launch platform, menus and background time do not spend it. `work/duel-ad-flow-check.gd` checks 90 active seconds in duo plus 90 in solo, encrypted persistence, and four solo completions followed by one duo triggering the next interstitial before its podium.
