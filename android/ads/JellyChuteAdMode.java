package com.godot.game;

/** Only Google's exact demo app AND demo units can skip production UMP setup. */
final class JellyChuteAdMode {
    static boolean usesGoogleDemoIds(String appId, String interstitial, String rewarded) {
        return "ca-app-pub-3940256099942544~3347511713".equals(appId)
            && "ca-app-pub-3940256099942544/1033173712".equals(interstitial)
            && "ca-app-pub-3940256099942544/5354046379".equals(rewarded);
    }
}