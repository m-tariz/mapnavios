BIKENAV FOR iPHONE  (Full map mirror only)
==========================================
iPhone cannot read Google Maps notifications, so there is NO turn-by-turn / screen-off mode.
You get the "Full map" mode: the iPhone screen is sent to the bike screen (keep iPhone screen on).

PART 1 - BUILD THE APP ON GITHUB (no Mac needed)
 1. On github.com make a NEW repo (private is fine), e.g. BikeNav-iOS.
 2. Upload everything INSIDE this 4_iOS_Repo folder (project.yml, BikeNav, BikeNavUpload,
    BikeNavSetup, and the hidden .github folder - same as you did for the Android repo).
 3. Open the Actions tab -> "Build iOS IPA" runs by itself (about 5 minutes).
 4. Green tick -> open the run -> Artifacts -> download BikeNav-ipa -> unzip -> BikeNav.ipa.
    Red cross -> send me a screenshot of the error.

PART 2 - INSTALL ON IPHONE (from your Windows laptop)
 1. Install iTunes + iCloud from apple.com (NOT the Microsoft Store versions) and Sideloadly (sideloadly.io).
 2. iPhone: Settings -> Privacy & Security -> Developer Mode -> On (phone restarts).
 3. Plug iPhone in, open Sideloadly, drag BikeNav.ipa in, enter your Apple ID, press Start.
 4. iPhone: Settings -> General -> VPN & Device Management -> your Apple ID -> Trust.
 5. Free Apple ID limits: the app stops working after 7 days -> just press Start in Sideloadly again.
    The app + its 2 extensions use 3 of your 10 free App IDs per week.

PART 3 - USE
 1. iPhone hotspot: Settings -> Personal Hotspot -> turn on "Maximize Compatibility" (ESP32 needs 2.4 GHz).
 2. Power the bike screen; wait for the "Open BikeNav on your device!" screen with an IP.
 3. Open BikeNav on iPhone. Allow "Local Network" when asked (if you said No: Settings -> BikeNav -> Local Network).
 4. Tap Full map -> choose BikeNav -> Start Broadcast -> type the IP -> Start.
 5. Press Home, open Google Maps / Apple Maps. To stop: red status bar -> Stop, or Control Centre.
    If the Full map button does nothing, use the small round icon below it.

NOT TESTED: this code was written without a Mac, so the first build may need small fixes.
