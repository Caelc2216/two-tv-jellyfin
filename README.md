# Two TVs, one video

Runs [Jellyfin](https://jellyfin.org) on a Windows PC so two Roku TVs can play the same video together using SyncPlay.

It works with video files you have. It does not work with Netflix, Disney+ or similar apps.

## What you need

- A Windows 10 or 11 PC that stays on and awake while you watch
- The PC and both TVs on the same network (not guest Wi-Fi)
- Roku OS 15.1 or later on both TVs (Settings > System > About)
- Enough free space for the videos

## What the script changes

- Installs Jellyfin Server and Tailscale
- Creates `C:\JellyfinMedia` and gives Jellyfin read-only access to it
- Allows port 8096 through Windows Firewall, only from the local network and Tailscale
- Turns off sleep while plugged in, only if you add `-KeepAwake`

You can read [setup.ps1](setup.ps1) before running it.

## 1. Set up the PC

1. On this page, choose **Code > Download ZIP**, then extract it.
2. Open Start, type `PowerShell`, right-click it and choose **Run as administrator**.
3. Go to the extracted folder, changing the path if yours is different:

   ```powershell
   cd "$HOME\Downloads\two-tv-jellyfin-main\two-tv-jellyfin-main"
   ```

4. Run the setup:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\setup.ps1
   ```

To keep the videos on another drive, add `-MediaPath D:\Videos`. To skip remote access, add `-SkipTailscale`.

When it finishes, it shows the server address for the TVs. Reserve that address for the PC in your router's settings so it doesn't change.

## 2. Add a test video

1. Connect the iPhone by USB, unlock it and tap **Trust**.
2. In File Explorer, open the iPhone and copy one video into `C:\JellyfinMedia`.
3. In Jellyfin, open **Dashboard > Libraries** and scan the libraries.

## 3. Set up the TVs

1. Install **JellyRock** from the Roku Channel Store on both TVs.
2. Enter the server address from step 1 and sign in.
3. On the first TV, select the SyncPlay icon and start a group.
4. On the second TV, select the SyncPlay icon and join it.
5. Play the test video, then try pause and skip.

The TVs can be a fraction of a second apart. If you hear an echo, mute one.

## 4. Remote access (optional)

1. On the PC, open Tailscale and sign in with **your own** account.
2. In the Tailscale admin console, find this PC and choose **Share**. Send the invite to the person helping you.
3. They can then open Jellyfin at `http://<the PC's Tailscale address>:8096`.

Sharing only this PC keeps the two Tailscale networks separate. Do not forward port 8096 on your router.

## If something goes wrong

| Problem | Try this |
|---|---|
| TV can't find the server | Check that the PC is awake and on the same network, and that the address hasn't changed |
| Video stutters | Connect the PC by Ethernet. Some videos have to be converted during playback, which is slow on older PCs |
| No SyncPlay icon | Update JellyRock. In Jellyfin, check that the user is allowed to use SyncPlay |
| Jellyfin can't see the videos | Check that they are in the folder the script created, then scan again |

## Undo

Run `undo.ps1` the same way as `setup.ps1`, then uninstall the two programs. Your videos are not deleted.
