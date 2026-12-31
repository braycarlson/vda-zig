# Virtual Desktop Internals

This page documents the COM interfaces that the Windows 11 shell uses for virtual desktops. It can be used to add a method that vda-zig does not support, or to diagnose a failed call.

The page applies to build 26100.9457 (version 24H2, Enterprise Evaluation). The interface IDs change between builds. The SHA-256 of `twinui.pcshell.dll` in this build is `fba9d85a82d63a9d09958c77a6d27f65c14c213257e99d5acfaa733f505fdc82`.

## Binaries

| Binary | Description |
|---|---|
| `twinui.pcshell.dll` | The implementation, which is loaded into explorer. It contains `CVirtualDesktopManager`, `CVirtualDesktop`, `CVirtualDesktopNotifications`, `VirtualPinnedAppsHandler`, `CApplicationViewManager`, `MultitaskingViewVisibilityService` and the services for the hotkeys, the switcher and the animation. |
| `twinapi.dll` | The server of the public `CLSID_VirtualDesktopManager`. It forwards the calls to explorer, and it reconnects after explorer restarts. |
| `actxprxy.dll` | The proxies of the internal virtual desktop interfaces and the multitasking view interfaces. |
| `OneCoreUAPCommonProxyStub.dll` | The proxies of `IApplicationView`, `IApplicationViewCollection`, `IApplicationViewChangeListener`, the public `IVirtualDesktopManager` and the immersive monitor interfaces. |
| `Taskbar.dll` | A client that registers `IVirtualDesktopAnimationSyncNotification` to synchronize the taskbar with the animation. |
| `DesktopSwitcherDataModel.dll` | A client of the desktop controller and the data source of the desktop switcher. |
| `twinui.dll` | A client of the desktop manager, the notification service and the view collection. |

## Connection

The services of the shell are available through the class `CLSID_ImmersiveShell` `{C2F03A33-21F5-47FA-B4BB-156362A2F239}`. Create it with `CoCreateInstance` and `CLSCTX_LOCAL_SERVER`. It returns an `IServiceProvider`. Call `QueryService` with the ID of a service and the ID of an interface.

Explorer registers the class when it starts. If explorer is not running, `CoCreateInstance` returns `REGDB_E_CLASSNOTREG`.

An interface can only be used from another process if it has a registered proxy. The interfaces in `Windows.Internal.ComposableShell.Multitasking` do not have a proxy. `SID_VirtualDesktopController` returns an `IUnknown`, but its other interfaces are not available.

The class of the public `IVirtualDesktopManager` is in `twinapi.dll`. It forwards the calls to `VirtualDesktopsApi` in explorer.

## Services

| Service ID | Interface | Description |
|---|---|---|
| `SID_VirtualDesktopManager` `{C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B}` | `IVirtualDesktopManagerInternal2` | The desktop manager. It also returns `IVirtualDesktopManagerInternal`. |
| `SID_VirtualDesktopNotificationService` `{A501FDEC-4A09-464C-AE4E-1B9C21B84918}` | `IVirtualDesktopNotificationService` | The service that registers an `IVirtualDesktopNotification`. |
| `SID_VirtualDesktopPinnedApps` `{B5A399E7-1C87-46B8-88E9-FC5747B171BD}` | `IVirtualDesktopPinnedApps` | The service that pins windows and apps. |
| `IID_IApplicationViewCollection` `{1841C6D7-4F9D-42C0-AF41-8747538F10E5}` | `IApplicationViewCollection` | The window list of the shell. The service ID is the same as the interface ID. |
| `SID_MultitaskingViewVisibilityService` `{785702DD-B8EF-469F-8C19-E91B5F4CA564}` | `IMultitaskingViewVisibilityService` | The visibility of Task View, Alt+Tab and the desktop switcher. |
| `SID_VirtualDesktopAnimationSyncNotificationService` `{023B1604-45FE-4524-A708-AFFC39BE5564}` | `IVirtualDesktopAnimationSyncNotificationService` | The service that registers an `IVirtualDesktopAnimationSyncNotification`. |
| `SID_VirtualDesktopHotkeyHandler` `{A822A81E-15B6-4759-96A9-7B88F391557F}` | `IVirtualDesktopHotkeyHandler` | The handler of the desktop hotkeys. See [Known Issues](#known-issues) before you use it. |
| `SID_VirtualDesktopSwitcher` `{9813E2B3-29F9-4D41-B573-B7D903EB7621}` | `IVirtualDesktopSwitcherInvoker` | The desktop switcher. It returns `E_ACCESSDENIED` to another process. |
| `SID_VirtualDesktopTabletModePolicyService` `{615EC5E3-38FC-4058-ABAC-A204FCF42AC3}` | `IVirtualDesktopTabletModePolicyService` | The tablet mode policy. It requires an `IAppLayout`, which vda-zig does not define. |
| `SID_VirtualDesktopController` `{82847A3E-9D2B-4C5A-9205-0EA22BFF5492}` | `IUnknown` | The WinRT desktop controller. Its interfaces do not have a proxy. |
| `SID_VirtualDesktopDataSource` `{1E814A56-3460-4541-A8EA-5F34FCADC4D9}` | `IUnknown` | The WinRT data source of the switcher. Its interfaces do not have a proxy. |

## Interfaces

The number of a method is its index in the vtable. The indexes 0 to 2 are the methods of `IUnknown`. All of the methods return an `HRESULT`. A method that is marked with `[local]` does not have a proxy, and a call from another process crashes. The purpose of a parameter without a name is unknown.

### Desktops

```
IVirtualDesktop  {3F07F4BE-B107-441A-AF0F-39D82529072C}  actxprxy.dll
 3  IsViewVisible(IApplicationView* view, BOOL* visible)
 4  GetID(GUID* id)
 5  GetName(HSTRING* name)
 6  GetWallpaper(HSTRING* path)

IVirtualDesktop2 : IVirtualDesktop  {A871910E-6CC0-4E65-8B9B-458CE9115E30}  actxprxy.dll
 7  IsRemote(BOOL* remote)
```

### Desktop Manager

```
IVirtualDesktopManagerInternal  {4970BA3D-FD4E-4647-BEA3-D89076EF4B9C}  actxprxy.dll
 3  GetCount(UINT* count)
 4  MoveViewToDesktop(IApplicationView* view, IVirtualDesktop* desktop)
 5  CanViewMoveDesktops(IApplicationView* view, BOOL* can_move)
 6  GetCurrentDesktop(IVirtualDesktop** desktop)
 7  GetDesktops(IObjectArray** desktops)
 8  GetAdjacentDesktop(IVirtualDesktop* from, UINT direction, IVirtualDesktop** desktop)
 9  SwitchDesktop(IVirtualDesktop* desktop)
10  SwitchDesktopAndMoveForegroundView(IVirtualDesktop* desktop)
11  CreateDesktop(IVirtualDesktop** desktop)
12  MoveDesktop(IVirtualDesktop* desktop, UINT index)
13  RemoveDesktop(IVirtualDesktop* desktop, IVirtualDesktop* fallback)
14  FindDesktop(REFGUID id, IVirtualDesktop** desktop)
15  GetDesktopSwitchIncludeExcludeViews(IVirtualDesktop* desktop, IObjectArray** include, IObjectArray** exclude)
16  SetDesktopName(IVirtualDesktop* desktop, HSTRING name)
17  SetDesktopWallpaper(IVirtualDesktop* desktop, HSTRING path)
18  UpdateWallpaperPathForAllDesktops(HSTRING path)
19  CopyDesktopState(IApplicationView* target, IApplicationView* source)

IVirtualDesktopManagerInternal2 : IVirtualDesktopManagerInternal  {53F5CA0B-158F-4124-900C-057158060B27}  actxprxy.dll
20  CreateRemoteDesktop(HSTRING name, IVirtualDesktop** desktop)
21  SwitchRemoteDesktop(IVirtualDesktop* desktop, VirtualDesktopSwitchType type)
22  SwitchDesktopWithAnimation(IVirtualDesktop* desktop)
23  GetLastActiveDesktop(IVirtualDesktop** desktop)
24  WaitForAnimationToComplete()
```

### Notifications

```
IVirtualDesktopNotificationService  {0CD45E71-D927-4F15-8B0A-8FEF525337BF}  actxprxy.dll
 3  Register(IVirtualDesktopNotification* notification, DWORD* cookie)
 4  Unregister(DWORD cookie)

IVirtualDesktopNotification  {B9E5E94D-233E-49AB-AF5C-2B4541C3AADE}  actxprxy.dll
 3  VirtualDesktopCreated(IVirtualDesktop* desktop)
 4  VirtualDesktopDestroyBegin(IVirtualDesktop* desktop, IVirtualDesktop* fallback)
 5  VirtualDesktopDestroyFailed(IVirtualDesktop* desktop, IVirtualDesktop* fallback)
 6  VirtualDesktopDestroyed(IVirtualDesktop* desktop, IVirtualDesktop* fallback)
 7  VirtualDesktopMoved(IVirtualDesktop* desktop, UINT from, UINT to)
 8  VirtualDesktopNameChanged(IVirtualDesktop* desktop, HSTRING name)
 9  ViewVirtualDesktopChanged(IApplicationView* view)
10  CurrentVirtualDesktopChanged(IVirtualDesktop* old, IVirtualDesktop* new)
11  VirtualDesktopWallpaperChanged(IVirtualDesktop* desktop, HSTRING path)
12  VirtualDesktopSwitched(IVirtualDesktop* desktop, VirtualDesktopSwitchType type)
13  RemoteVirtualDesktopConnected(IVirtualDesktop* desktop)
```

### Pinning

```
IVirtualDesktopPinnedApps  {4CE81583-1E4C-4632-A621-07A53543148F}  actxprxy.dll
 3  IsAppIdPinned(PCWSTR app_id, BOOL* pinned)
 4  PinAppID(PCWSTR app_id)
 5  UnpinAppID(PCWSTR app_id)
 6  IsViewPinned(IApplicationView* view, BOOL* pinned)
 7  PinView(IApplicationView* view)
 8  UnpinView(IApplicationView* view)
```

### Application Views

The indexes 3 to 5 of `IApplicationView` are the methods of `IInspectable`.

```
IApplicationView : IInspectable  {372E1D3B-38D3-42E4-A15B-8AB2B178F513}  OneCoreUAPCommonProxyStub.dll
 6  SetFocus()
 7  SwitchTo()
 8  TryInvokeBack(IAsyncCallback* callback)
 9  GetThumbnailWindow(HWND* window)
10  GetMonitor(IImmersiveMonitor** monitor)
11  GetVisibility(BOOL* visible)
12  SetCloak(APPLICATION_VIEW_CLOAK_TYPE type, BOOL cloak)
13  GetPosition(REFIID iid, void** position)
14  SetPosition(IApplicationViewPosition* position)
15  InsertAfterWindow(HWND window)
16  GetExtendedFramePosition(RECT* rect)
17  GetAppUserModelId(PWSTR* app_id)
18  SetAppUserModelId(PCWSTR app_id)
19  IsEqualByAppUserModelId(PCWSTR app_id, BOOL* equal)
20  GetViewState(UINT* state)
21  SetViewState(UINT state)
22  GetNeediness(BOOL* neediness)
23  GetLastActivationTimestamp(ULONGLONG* timestamp)
24  SetLastActivationTimestamp(ULONGLONG timestamp)
25  GetVirtualDesktopId(GUID* id)
26  SetVirtualDesktopId(REFGUID id)
27  GetShowInSwitchers(BOOL* show)
28  SetShowInSwitchers(BOOL show)
29  GetScaleFactor(UINT* factor)
30  CanReceiveInput(BOOL* can_receive)
31  GetCompatibilityPolicyType(APPLICATION_VIEW_COMPATIBILITY_POLICY* policy)
32  SetCompatibilityPolicyType(APPLICATION_VIEW_COMPATIBILITY_POLICY policy)
33  GetPositionerPriority(IShellPositionerPriority** priority)
34  SetPositionerPriority(IShellPositionerPriority* priority)
35  GetSizeConstraints(IImmersiveMonitor* monitor, SIZE* min, SIZE* max)
36  GetSizeConstraintsForDpi(UINT dpi, SIZE* min, SIZE* max)
37  SetSizeConstraintsForDpi(const UINT* dpi, const SIZE* min, const SIZE* max)
38  QuerySizeConstraintsFromApp()  [local]
39  OnMinSizePreferencesUpdated(HWND window)
40  ApplyOperation(IApplicationViewOperation* operation)
41  IsTray(BOOL* tray)
42  IsInHighZOrderBand(BOOL* high)
43  IsSplashScreenPresented(BOOL* presented)
44  Flash()
45  GetRootSwitchableOwner(IApplicationView** owner)
46  EnumerateOwnershipTree(IObjectArray** views)
47  GetEnterpriseId(PWSTR* id)
48  GetEnterpriseChromePreference(BOOL* preference)
49  IsMirrored(BOOL* mirrored)
50  GetFrameworkViewType(FRAMEWORK_VIEW_TYPE* type)
51  GetCanTab(BOOL* can_tab)
52  SetCanTab(BOOL can_tab)
53  GetIsTabbed(BOOL* tabbed)
54  SetIsTabbed(BOOL tabbed)
55  RefreshCanTab()
56  GetIsOccluded(BOOL* occluded)
57  SetIsOccluded(BOOL occluded)
58  UpdateEngagementFlags(VIEW_ENGAGEMENT_FLAGS, VIEW_ENGAGEMENT_FLAGS)
59  SetForceActiveWindowAppearance(BOOL force)
60  GetLastActivationFILETIME(FILETIME* time)
61  GetPersistingStateName(PWSTR* name)

IApplicationViewCollection  {1841C6D7-4F9D-42C0-AF41-8747538F10E5}  OneCoreUAPCommonProxyStub.dll
 3  GetViews(IObjectArray** views)
 4  GetViewsByZOrder(IObjectArray** views)
 5  GetViewsByAppUserModelId(PCWSTR app_id, IObjectArray** views)
 6  GetViewForHwnd(HWND window, IApplicationView** view)
 7  GetViewForApplication(IImmersiveApplication* application, IApplicationView** view)
 8  GetViewForAppUserModelId(PCWSTR app_id, IApplicationView** view)
 9  GetViewInFocus(IApplicationView** view)
10  TryGetLastActiveVisibleView(IApplicationView** view)
11  RefreshCollection()
12  RegisterForApplicationViewChanges(IApplicationViewChangeListener* listener, DWORD* cookie)
13  UnregisterForApplicationViewChanges(DWORD cookie)

IApplicationViewCollectionManagement : IApplicationViewCollection  {52840C9B-DBCA-427B-94CD-6989EE80A480}  OneCoreUAPCommonProxyStub.dll
14  AddWin32ApplicationView(IClassicWindowExternal* window, IApplicationView** view)
15  AddWinRTApplicationView(IImmersiveApplication* application, IUnknown*)
16  AddApplicationView(IApplicationView* view)
17  RemoveApplicationView(IApplicationView* view, REMOVE_APPLICATION_VIEW_OPTIONS options)
18  SetViewInFocus(IApplicationView* view)
19  SetViewPendingFocus(IApplicationView* view)
20  HandleWindowReplaced(HWND old, HWND new)  [local]
21  RaiseApplicationViewChanged(IApplicationView* view, APPLICATION_VIEW_CHANGE change, IUnknown* context)

IApplicationViewChangeListener  {727F9E97-76EE-497B-A942-B6371328485C}  OneCoreUAPCommonProxyStub.dll
 3  OnApplicationViewChanged(IApplicationView* view, APPLICATION_VIEW_CHANGE change, IUnknown* context)
```

`IApplicationViewCollection2` `{BC0E1680-C223-45E5-A40F-EFC7D939FE18}` has a proxy, but it is not implemented in this build. `QueryInterface` returns `E_NOINTERFACE`.

### Multitasking Views

```
IMultitaskingViewVisibilityService  {AC11CDA3-1601-4AD7-A40E-FE2CED187307}  actxprxy.dll
 3  IsViewVisible(MULTITASKING_VIEW_TYPES mask, MULTITASKING_VIEW_TYPES* visible)
 4  Register(IMultitaskingViewVisibilityNotification* notification, DWORD* cookie)
 5  Unregister(DWORD cookie)

IMultitaskingViewVisibilityNotification  {C59A7A3C-0676-4526-8192-5D0BF9B89B95}  actxprxy.dll
 3  MultitaskingViewShown(MULTITASKING_VIEW_TYPES type)
 4  MultitaskingViewDismissed(MULTITASKING_VIEW_TYPES type)
```

### Animation, Hotkeys and Switcher

```
IVirtualDesktopAnimationSyncNotificationService  {0DDAF2D8-C38F-4638-95FC-FB9C6DDAE52F}  actxprxy.dll
 3  Register(IVirtualDesktopAnimationSyncNotification* notification, DWORD* cookie)
 4  Unregister(DWORD cookie)

IVirtualDesktopAnimationSyncNotification  {6CAFD3F1-05D1-4D26-A32A-9907A72C920B}  actxprxy.dll
 3  CurrentVirtualDesktopChangedAnimated(IVirtualDesktop* old, IVirtualDesktop* new)

IVirtualDesktopHotkeyHandler  {44B664EC-253C-4F5C-827B-78FB573756AE}  actxprxy.dll
 3  HandleHotkey(IMMERSIVE_HOT_KEY_ID id)

IVirtualDesktopSwitcherInvoker  {7A25165A-86F1-4B4A-B1D2-E89650CD9589}  actxprxy.dll
 3  ShowVirtualDesktopSwitcher(HMONITOR monitor, VIRTUAL_DESKTOP_SWITCHER_INVOKE_DETAILS details)
 4  DismissVirtualDesktopSwitcher()

IVirtualDesktopTabletModePolicyService  {56B32065-0BB3-42E2-975D-A559DE1316E8}  actxprxy.dll
 3  TabletModePositionerControlLost(IAppLayout* layout)

IVirtualDesktopAccessibility  {9975B71D-0A84-4909-BDDE-B455BBFA55C6}  actxprxy.dll
 3  GetCurrentDesktopName(BSTR* name)
```

`IVirtualDesktopAccessibility` is not returned by any of the services on this page.

## Enumerations

The direction of `GetAdjacentDesktop` is one of these values. Left and right are reversed in a right-to-left language. The names of the values 5 and 6 are from vda-zig.

| Value | Name | Description |
|---|---|---|
| `3` | Left | The previous desktop. |
| `4` | Right | The next desktop. |
| `5` | Forward | The next desktop in any language. |
| `6` | Backward | The previous desktop in any language. |

The names of `APPLICATION_VIEW_CHANGE` are from the shell. The value 5 is logged as `AVC_HIDDEN`, and it is sent when a new window is added to a desktop.

```
APPLICATION_VIEW_CHANGE
 0  AVC_ADDED                                  11  AVC_REMOVED_FROM_SWITCHERS
 1  AVC_REMOVED                                12  AVC_THUMBNAIL_WINDOW
 2  AVC_FORGOTTEN                              13  AVC_MONITOR_CHANGED
 3  AVC_VISIBLE                                14  AVC_WINDOW_CHANGED
 4  AVC_HIDDEN                                 15  AVC_SIZE_CONSTRAINTS
 5  (logged as AVC_HIDDEN)                     16  AVC_TRAY_CHANGED
 6  AVC_NEEDINESS                              17  AVC_OWNER_CHANGED
 7  AVC_FOCUS                                  18  AVC_ENTERPRISEID_CHANGED
 8  AVC_PENDING_FOCUS                          19  AVC_ENTERPRISE_CHROME_PREFERENCE_CHANGED
 9  AVC_UNFOCUS                                20  AVC_CANTAB
10  AVC_SHOW_IN_SWITCHERS
```

The values of `MULTITASKING_VIEW_TYPES` are bits, and `IsViewVisible` accepts a combination of them. The bits for snap assist and the PPI views are not included in this list.

```
MULTITASKING_VIEW_TYPES
0x01  Alt+Tab
0x02  Task View
0x10  Virtual desktop switcher
```

`HandleHotkey` accepts these values of `IMMERSIVE_HOT_KEY_ID`. It returns `E_NOTIMPL` for other values, and `TYPE_E_OUTOFBOUNDS` if there is no desktop in that direction.

```
IMMERSIVE_HOT_KEY_ID
 36  Switch to the desktop on the left
 37  Switch to the desktop on the right
 38  Create a desktop and switch to it
 39  Remove the current desktop
109  Move the foreground window to the desktop on the left and switch with it
110  Move the foreground window to the desktop on the right and switch with it
```

`VirtualDesktopSwitchType` is 0 if you switch with Win+Ctrl+arrow, `SwitchDesktop`, `SwitchDesktopWithAnimation` or `SwitchDesktopAndMoveForegroundView`. `SwitchRemoteDesktop` can also switch to a local desktop, and its type is passed to `VirtualDesktopSwitched`.

## Special Desktop IDs

These IDs are returned by `GetVirtualDesktopId` and the public `GetWindowDesktopId`.

| Desktop ID | Description |
|---|---|
| `{C2DDEA68-66F2-4CF9-8264-1BFD00FBBBAC}` | A window that is pinned with `PinView`. |
| `{BB64D5B7-4DE3-4AB2-A87C-DB7601AEA7DC}` | A window of an app that is pinned with `PinAppID`. |
| `{00000000-0000-0000-0000-000000000000}` | A window that does not have its own desktop, such as an owned window. |

## Behavior

### Switching

- `SwitchDesktop` changes the current desktop before it returns. The events are then sent from an RPC thread: `CurrentVirtualDesktopChanged`, followed by `VirtualDesktopSwitched`.
- If the desktop is already the current desktop, only `VirtualDesktopSwitched` is sent.
- `SwitchDesktopWithAnimation` also changes the current desktop before it returns. `WaitForAnimationToComplete` waits for the animation, which lasts about 370 ms.
- `SwitchDesktopAndMoveForegroundView` moves the foreground window to the new desktop. For a console application, this is the console.
- The windows on the other desktops are cloaked by the shell. Their `DWMWA_CLOAKED` attribute is `DWM_CLOAKED_SHELL` (2). A window manager must ignore these windows when it enumerates the top-level windows.
- `GetLastActiveDesktop` returns the desktop before the last switch, even if it has been removed. Until the first switch after explorer starts, it returns a desktop that is not in `GetDesktops`.
- `CurrentVirtualDesktopChangedAnimated` is not sent if you switch with the API, the keyboard or the hotkey handler. Only the taskbar registers for it.

### Desktop List

- The shell does not limit the number of desktops. It was tested with 40 desktops. vda-zig supports `DESKTOPS_MAX` desktops, and `createDesktop` and `getDesktops` return `DesktopLimitReached` if there are more.
- `RemoveDesktop` returns `E_INVALIDARG` if the fallback is the desktop to remove, a desktop that is not in the list or a remote desktop. The only desktop cannot be removed, because it does not have a valid fallback.
- `CreateDesktop`, `CreateRemoteDesktop`, `MoveDesktop`, `MoveViewToDesktop` and `RemoveDesktop` return `ERROR_INVALID_STATE` while the shell has suspended desktop changes. Task View and Alt+Tab do not suspend them.
- `MoveDesktop` returns `S_OK` if the desktop is already at the index, and `E_INVALIDARG` if the index is past the end of the list.
- `SetDesktopName` accepts a name of at least 300,000 UTF-16 code units. A null `HSTRING` removes the name, and `GetName` then returns an empty string.
- vda-zig supports names and wallpaper paths of up to `NAME_LEN_MAX` UTF-8 bytes. A longer string returns `StringTooLong`. In a notification, a longer string is truncated.
- `FindDesktop` returns `TYPE_E_ELEMENTNOTFOUND` if the ID does not exist.
- `GetAdjacentDesktop` returns `TYPE_E_OUTOFBOUNDS` if there is no desktop in that direction. If the first argument is null, it returns the first desktop for right and forward, and the last desktop for left and backward.
- `CreateRemoteDesktop` adds a desktop to the end of the list. `IsRemote` returns true for this desktop. `RemoteVirtualDesktopConnected` is not sent.

### Wallpapers

- `SetDesktopWallpaper` saves the path for a desktop, and sends `VirtualDesktopWallpaperChanged`. The wallpaper is applied when the desktop is the current desktop. A null `HSTRING` removes the path.
- `UpdateWallpaperPathForAllDesktops` saves and applies the path for all desktops. `VirtualDesktopWallpaperChanged` is sent for each desktop.
- `SPI_SETDESKWALLPAPER` changes the path of the current desktop.
- `GetWallpaper` returns an empty string if the background is a solid color, a slideshow or Windows Spotlight, or if background images are turned off. This is also true for a desktop with its own path.

### Moving Windows

- The public `MoveWindowToDesktop` returns `E_ACCESSDENIED` for a window of another process. `MoveViewToDesktop` does not have this restriction, and it is used by vda-zig.
- `CanViewMoveDesktops` returns false for a window in the UIAccess or system tools z-order band, and for an app bar of the shell. It returns true for a window that is registered with `SHAppBarMessage`.
- `ViewVirtualDesktopChanged` is sent for each move.
- `CopyDesktopState` copies the desktop and the pin state of the source view to the target view.

### Owned and Tool Windows

- A window and the windows that it owns are on the same desktop. If you move the owner, or an owned window with `WS_EX_APPWINDOW`, all of these windows are moved. The owned windows are cloaked with the owner.
- An owned window without `WS_EX_APPWINDOW` does not have its own desktop. Its desktop ID is zero, and `IsViewVisible` returns true for each desktop.
- The public `IsWindowOnCurrentVirtualDesktop` returns true for an owned window without its own desktop, even if it is cloaked with its owner on another desktop.
- `MoveViewToDesktop` returns `ERROR_INVALID_STATE` for an owned window without its own desktop. The desktop ID of the view is changed, but the window remains on the desktop of its owner.
- `PinView` succeeds for an owned window without its own desktop. Only the view of this window is marked as pinned.
- A window with `WS_EX_TOOLWINDOW` that is not owned does not have a view, and `GetViewForHwnd` returns `TYPE_E_ELEMENTNOTFOUND`. The shell does not cloak this window, and it is displayed on all desktops.
- For a window without its own desktop, vda-zig uses the root owner of the window. For a child window, it uses the top-level window.

### Application Views

- The getters of `IApplicationView` can be called from another process, except for the methods in this list.
- `GetRuntimeClassName`, `GetViewState`, `SetShowInSwitchers` and `SetLastActivationTimestamp` return `E_NOTIMPL` for a Win32 window.
- `GetPositionerPriority` returns `REGDB_E_IIDNOTREG` to another process, because `IShellPositionerPriority` does not have a proxy.
- `SetFocus` returns `E_ACCESSDENIED` to another process.
- `GetRootSwitchableOwner` returns the view of the owner, or `ERROR_NOT_FOUND` if the window is not owned.
- `IsTray` and `GetShowInSwitchers` return true for a window with a taskbar button. This includes a window that is not owned and an owned window with `WS_EX_APPWINDOW`.

### Pinning

- `PinView` changes the desktop ID of a window, and `PinAppID` changes the desktop ID of each window of an app. The IDs are listed in [Special Desktop IDs](#special-desktop-ids).
- For a pinned window, `IsViewVisible` returns true for each desktop. `IsViewPinned` returns true if the window or its app is pinned.
- `IsAppIdPinned`, `PinAppID` and `UnpinAppID` return `RPC_X_NULL_REF_POINTER` if the app ID is null.
- `ViewVirtualDesktopChanged` is sent each time a window or an app is pinned or unpinned.

### Notifications

- The callbacks run on COM RPC threads in the MTA. Two callbacks for the same switch can run on different threads. If the order is important, you must synchronize them.
- A callback can call the shell, such as `GetID`, `GetDesktops` or `GetThumbnailWindow`, without a deadlock.
- Explorer calls one listener at a time. A callback that blocks delays all of the listeners. `SwitchDesktop` does not wait for the listeners.
- COM can reference a listener after `Unregister` returns. If explorer has terminated, the references are not released. Call `CoDisconnectObject` before you reuse the memory of a listener.
- In an STA, the callbacks only run while the thread processes messages.

### Explorer Restarts

- After explorer terminates, a call on an existing proxy returns `RPC_S_SERVER_UNAVAILABLE`. `CoCreateInstance` returns `REGDB_E_CLASSNOTREG` until the new explorer registers `CLSID_ImmersiveShell`.
- The shell is available about one second after `explorer.exe` starts. You must create a new connection and register the listeners again.
- Explorer saves the desktop of each window in the registry under `SessionInfo`. The windows return to their desktops after the restart.
- The `Service` type of vda-zig reconnects when it receives `ServiceNotConnected`, and registers the listeners again.

### Known Issues

- If another process calls `HandleHotkey` with 36, 37 or 38, the action is performed, but the animation of explorer stops working until explorer is restarted. `WaitForAnimationToComplete` and `SwitchDesktopWithAnimation` then block, and Win+Ctrl+arrow does not switch the desktop. `SwitchDesktop` still works. The values 39, 109 and 110 do not have this issue.
- `ShowVirtualDesktopSwitcher` returns `E_ACCESSDENIED` to another process.
- `IApplicationViewCollectionManagement` can add, remove and focus windows in the window list of the shell. It is not included in vda-zig, because these methods change the state of the shell.

## Error Codes

| Value | Name | Cause | Error in vda-zig |
|---|---|---|---|
| `0x80040154` | `REGDB_E_CLASSNOTREG` | Explorer is not running. | `ServiceNotConnected` |
| `0x800706BA` | `RPC_S_SERVER_UNAVAILABLE` | The proxy is from an explorer that has terminated. | `ServiceNotConnected` |
| `0x80010108` | `RPC_E_DISCONNECTED` | The object is disconnected, or the view collection is not attached before a switch. | `ServiceNotConnected` |
| `0x8002802B` | `TYPE_E_ELEMENTNOTFOUND` | The ID does not exist in `FindDesktop`, or the window does not have a view in `GetViewForHwnd`. | `DesktopNotFound` or `WindowNotFound` |
| `0x80028CA1` | `TYPE_E_OUTOFBOUNDS` | There is no desktop in the direction of `GetAdjacentDesktop` or `HandleHotkey`. | `DesktopNotFound` |
| `0x80070005` | `E_ACCESSDENIED` | Another process called the public `MoveWindowToDesktop`, `ShowVirtualDesktopSwitcher` or `IApplicationView::SetFocus`. | `AccessDenied` |
| `0x80070057` | `E_INVALIDARG` | The desktop is not in the list, or the direction, index or fallback is not valid. | `InvalidArgument` |
| `0x800706F4` | `RPC_X_NULL_REF_POINTER` | A required argument is null. | `InvalidArgument` |
| `0x8007139F` | `ERROR_INVALID_STATE` | Desktop changes are suspended, or an owned window without its own desktop was moved. | `InvalidState` |
| `0x80004005` | `E_FAIL` | `GetLastActiveDesktop` does not have a last desktop. | `ComCallFailed` |

## Registry

Explorer loads these values when it starts, and saves them when they change. Use them only to read the state of the desktops. The keys are in `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer`.

| Key or Value | Description |
|---|---|
| `VirtualDesktops\VirtualDesktopIDs` | The IDs of the desktops in order. It is a `REG_BINARY` value with 16 bytes for each ID. |
| `VirtualDesktops\CurrentVirtualDesktop` | The ID of the current desktop. It is a `REG_BINARY` value with 16 bytes. |
| `VirtualDesktops\Desktops\{id}\Name` | The name of a desktop as `REG_SZ`. It exists after a name is set. |
| `VirtualDesktops\Desktops\{id}\Wallpaper` | The wallpaper path of a desktop as `REG_SZ`. It exists after a wallpaper is set. |
| `VirtualDesktops\PinnedApps\<app id>` | A `REG_DWORD` of 0 for each app that is pinned with `PinAppID`. |
| `SessionInfo\<session>\ApplicationViewManagement\W32:<hwnd>` | The desktop and the cloak type of a window. Explorer restores them after a restart. |
