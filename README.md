# Stream Companion

![Android app - main screen](./docs/android_main_screen.jpg)

At this stage, just few words on it: 
it's an app for streamers using OBS. Right now, the app is communicating with OBS using WebSocket.

![OBS WebSocet settings](./docs/obs_websocket.jpg)

At this moment, it can switch current scene, mute/unmute audio sources and... preview a video directly from OBS. This functionality is using a RTSP Server plugin for OBS.

![OBS RTSP Server plugin settings](./docs/obs_rtsp.jpg)

What will come next? We'll see :) 

## Building

Standard Flutter way:

```bash
flutter clean
flutter pub get
flutter build apk --release
flutter install
```
