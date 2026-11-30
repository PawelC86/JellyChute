package com.godot.game;

public final class GoogleDemoAdsCheck {
    public static void main(String[] args) {
        String app = "ca-app-pub-3940256099942544~3347511713";
        String interstitial = "ca-app-pub-3940256099942544/1033173712";
        String rewarded = "ca-app-pub-3940256099942544/5354046379";
        if (!JellyChuteAdMode.usesGoogleDemoIds(app, interstitial, rewarded))
            throw new AssertionError("Official demo configuration must be permitted");
        String[] invalid = {null, "", "ca-app-pub-1111111111111111/1234567890", app + "-other"};
        for (String value : invalid) {
            if (JellyChuteAdMode.usesGoogleDemoIds(value, interstitial, rewarded)
                || JellyChuteAdMode.usesGoogleDemoIds(app, value, rewarded)
                || JellyChuteAdMode.usesGoogleDemoIds(app, interstitial, value))
                throw new AssertionError("Any missing or non-demo ID must require UMP");
        }
        System.out.println("PASS exact Google demo IDs; mixed, production and missing IDs require UMP");
    }
}