"""Builds Stayville.rbxlx (a Roblox place file) from the Luau sources in src/."""
import os
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")

_ref = [0]


def ref():
    _ref[0] += 1
    return "RBX%08X" % _ref[0]


def read(rel):
    with open(os.path.join(SRC, rel), encoding="utf-8") as f:
        text = f.read()
    # CDATA cannot contain "]]>"; split it if it ever appears
    return text.replace("]]>", "]]]]><![CDATA[>")


def item(cls, name, props="", children=""):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>{props}</Properties>{children}</Item>'
    )


def script(cls, name, rel):
    src = read(rel)
    return item(cls, name, f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>')


def folder(name, children):
    return item("Folder", name, "", children)


def build(out_path):
    workspace = item("Workspace", "Workspace", '<bool name="StreamingEnabled">false</bool>')
    lighting = item("Lighting", "Lighting", '<token name="Technology">4</token><float name="ClockTime">10</float>')
    replicated = item(
        "ReplicatedStorage",
        "ReplicatedStorage",
        "",
        folder(
            "Shared",
            script("ModuleScript", "Config", "shared/Config.lua")
            + script("ModuleScript", "IntroPath", "shared/IntroPath.lua")
            + script("ModuleScript", "Lore", "shared/Lore.lua"),
        ),
    )
    server = item(
        "ServerScriptService",
        "ServerScriptService",
        "",
        folder(
            "Server",
            script("Script", "Main", "server/Main.server.lua")
            + "".join(script("ModuleScript", n, f"server/{n}.lua") for n in [
                "Layout", "BuildKit", "TerrainGen", "Flora", "Props", "HouseKit", "Furniture",
                "Houses", "Diner", "Town", "Spots", "WorldBuilder", "DayNight",
                "HouseService", "LifeService", "MonsterService", "SocialService",
                "Noise", "HideService", "WatcherService", "ListenerService", "DirectorService", "IntroService",
                "DataService", "ShopService", "ReviveService", "LobbyService", "ItemService", "EscapeService",
                "NoteService", "CreatureKit", "NightCreatures", "CreatureService", "TownLife"]),
        ),
    )
    starter = item(
        "StarterPlayer",
        "StarterPlayer",
        '<float name="CameraMaxZoomDistance">22</float><float name="CameraMinZoomDistance">0.5</float>',
        item(
            "StarterPlayerScripts",
            "StarterPlayerScripts",
            "",
            script("LocalScript", "Atmosphere", "client/Atmosphere.client.lua")
            + script("LocalScript", "HUD", "client/HUD.client.lua")
            + script("LocalScript", "Intro", "client/Intro.client.lua")
            + script("LocalScript", "Fx", "client/Fx.client.lua")
            + script("LocalScript", "Menu", "client/Menu.client.lua"),
        ),
    )
    first = item("ReplicatedFirst", "ReplicatedFirst", "", script("LocalScript", "Loading", "first/Loading.client.lua"))
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        "<External>null</External><External>nil</External>"
        + workspace + lighting + first + replicated + server + starter
        + "</roblox>"
    )
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(xml)
    print("wrote", out_path, len(xml), "bytes")


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Stayville.rbxlx"))
