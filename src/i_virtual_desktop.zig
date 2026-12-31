const std = @import("std");
const com = @import("com.zig");
const guid = @import("guid.zig");
const vd = @import("vd.zig");

const assert = std.debug.assert;
const GUID = guid.GUID;
const HRESULT = vd.HRESULT;
const HSTRING = com.HSTRING;
const IApplicationView = @import("i_application_view.zig").IApplicationView;

const IVirtualDesktopVtbl = extern struct {
    base: com.IUnknownVtbl,
    IsViewVisible: *const fn (*IVirtualDesktop, *IApplicationView, *i32) callconv(.winapi) HRESULT,
    GetID: *const fn (*IVirtualDesktop, *GUID) callconv(.winapi) HRESULT,
    GetName: *const fn (*IVirtualDesktop, *HSTRING) callconv(.winapi) HRESULT,
    GetWallpaper: *const fn (*IVirtualDesktop, *HSTRING) callconv(.winapi) HRESULT,
};

pub const IVirtualDesktop = extern struct {
    vtable: *const IVirtualDesktopVtbl,

    pub fn getId(self: *IVirtualDesktop) vd.Error!GUID {
        var id: GUID = GUID.ZERO;
        const hr = self.vtable.GetID(self, &id);

        try vd.hresultToError(hr);

        return id;
    }

    pub fn getName(self: *IVirtualDesktop, buf: []u8) vd.Error![]const u8 {
        assert(buf.len > 0);

        var name: HSTRING = .empty;
        const hr = self.vtable.GetName(self, &name);

        try vd.hresultToError(hr);
        defer com.deleteHString(name);

        return com.hstringToUtf8(name, buf);
    }

    pub fn getWallpaper(self: *IVirtualDesktop, buf: []u8) vd.Error![]const u8 {
        assert(buf.len > 0);

        var path: HSTRING = .empty;
        const hr = self.vtable.GetWallpaper(self, &path);

        try vd.hresultToError(hr);
        defer com.deleteHString(path);

        return com.hstringToUtf8(path, buf);
    }

    pub fn isViewVisible(self: *IVirtualDesktop, view: *IApplicationView) vd.Error!bool {
        var visible: i32 = 0;
        const hr = self.vtable.IsViewVisible(self, view, &visible);

        try vd.hresultToError(hr);

        return visible != 0;
    }
};
