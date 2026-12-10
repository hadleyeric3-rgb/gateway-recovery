const std = @import("std");

const Gateway = struct {
    address: []const u8,
    interface: []const u8,
};

fn parseDefaultRoute(output: []const u8) ?Gateway {
    var lines = std.mem.splitScalar(u8, output, '\n');

    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');

        const first = words.next() orelse continue;
        if (!std.mem.eql(u8, first, "default")) continue;

        var address: ?[]const u8 = null;
        var interface: ?[]const u8 = null;

        while (words.next()) |word| {
            if (std.mem.eql(u8, word, "via")) {
                address = words.next();
            } else if (std.mem.eql(u8, word, "dev")) {
                interface = words.next();
            }
        }

        if (address != null and interface != null) {
            return .{
                .address = address.?,
                .interface = interface.?,
            };
        }
    }

    return null;
}

fn validIPv4(address: []const u8) bool {
    var parts = std.mem.splitScalar(u8, address, '.');
    var count: usize = 0;

    while (parts.next()) |part| {
        if (part.len == 0 or part.len > 3) return false;

        const value = std.fmt.parseInt(u16, part, 10) catch return false;
        if (value > 255) return false;

        count += 1;
    }

    return count == 4;
}

pub fn main() void {
    std.debug.print(
        \\
        \\====================================
        \\     GATEWAY RECOVERY & AUDIT
        \\          Zig 0.17.1
        \\====================================
        \\
        \\PROJECT: ~/gateway-recovery
        \\
        \\Run this command to identify your gateway:
        \\
        \\    ip route
        \\
        \\Look for:
        \\    default via 192.168.1.1 dev wlan0
        \\
        \\The address after 'via' is your gateway.
        \\
        \\RECOVERY OPTIONS:
        \\
        \\1. Check saved administrator passwords.
        \\2. Check the gateway manufacturer's recovery
        \\   procedure.
        \\3. Contact the gateway owner or ISP.
        \\4. Factory reset if authorized and necessary.
        \\
        \\This tool does not attempt login passwords.
        \\
        \\====================================
        \\
    , .{});
}

test "parse default route" {
    const result = parseDefaultRoute(
        "default via 192.168.1.1 dev wlan0 proto dhcp",
    ).?;

    try std.testing.expectEqualStrings(
        "192.168.1.1",
        result.address,
    );

    try std.testing.expectEqualStrings(
        "wlan0",
        result.interface,
    );
}

test "reject missing gateway" {
    try std.testing.expect(
        parseDefaultRoute("192.168.1.0/24 dev wlan0") == null,
    );
}

test "reject empty route" {
    try std.testing.expect(parseDefaultRoute("") == null);
}

test "valid IPv4" {
    try std.testing.expect(validIPv4("192.168.1.1"));
    try std.testing.expect(validIPv4("10.0.0.1"));
}

test "invalid IPv4" {
    try std.testing.expect(!validIPv4("300.1.1.1"));
    try std.testing.expect(!validIPv4("192.168.1"));
}
