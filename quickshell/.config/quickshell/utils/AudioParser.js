// AudioParser.js — pure PipeWire/WirePlumber audio state parser and planner.
//
// Input: the JSON array printed by `pw-dump`.
// Output: cards, devices, profiles and UI groups. It makes no assumptions about
// card names or a particular profile scheme: UCM (HiFi + routes), ACP
// (output:/input:/duplex profiles), Bluetooth (a2dp/hfp) and virtual devices are
// all normalized into the same shape.
//
// This file is intentionally QML-free so it can also be loaded from Node for
// fixture tests. In QML:
//
//     import "../utils/AudioParser.js" as AudioParser
//     AudioParser.parseDump(dump)

function asArray(value) {
    if (Array.isArray(value))
        return value
    return value === undefined || value === null ? [] : [value]
}

function toInt(value, fallback) {
    var n = Number(value)
    if (isNaN(n))
        return fallback === undefined ? -1 : fallback
    return Math.floor(n)
}

function toStr(value) {
    return value === undefined || value === null ? "" : String(value)
}

function hasOwn(obj, key) {
    return Object.prototype.hasOwnProperty.call(obj, key)
}

function propsOf(obj) {
    return (obj && obj.info && obj.info.props) ||
           (obj && obj.props) ||
           {}
}

function paramsOf(obj) {
    return (obj && obj.info && obj.info.params) || {}
}

// Spa pods are nested arrays; search the Audio/Sink and Audio/Source class
// markers instead of relying on a fixed layout.
function containsStringDeep(value, target) {
    if (typeof value === "string")
        return value === target
    if (Array.isArray(value)) {
        for (var i = 0; i < value.length; i++) {
            if (containsStringDeep(value[i], target))
                return true
        }
        return false
    }
    if (value && typeof value === "object") {
        for (var key in value) {
            if (hasOwn(value, key) && containsStringDeep(value[key], target))
                return true
        }
    }
    return false
}

function translate(text) {
    var original = toStr(text)
    var t = original
    if (t === "")
        return ""

    t = t.replace(/^Play HiFi quality Music\s*/i, "HiFi ")
    t = t.replace(/HDMI \/ DisplayPort (\d+) Output/gi, "HDMI / DisplayPort $1")
    if (/^off$/i.test(t) || /^off$/i.test(original))
        t = "Off"
    return t
}

function profileFlags(profile) {
    var classes = profile ? profile.classes : null
    var hasSink = containsStringDeep(classes, "Audio/Sink")
    var hasSource = containsStringDeep(classes, "Audio/Source")
    var supportsOutput = hasSink
    var supportsInput = hasSource

    if (hasSink || hasSource)
        return { supportsOutput: supportsOutput, supportsInput: supportsInput }

    var name = (toStr(profile && profile.name) + " " +
                toStr(profile && profile.description)).toLowerCase()

    if (name.indexOf("off") >= 0) {
        supportsOutput = false
        supportsInput = false
    } else if (name.indexOf("a2dp") >= 0) {
        supportsOutput = true
        supportsInput = false
    } else if (name.indexOf("duplex") >= 0 || name.indexOf("+") >= 0) {
        supportsOutput = true
        supportsInput = true
    } else if (name.indexOf("output:") >= 0) {
        supportsOutput = true
        supportsInput = false
    } else if (name.indexOf("input:") >= 0) {
        supportsOutput = false
        supportsInput = true
    } else if (name.indexOf("headset") >= 0 || name.indexOf("handsfree") >= 0 ||
               name.indexOf("hfp") >= 0) {
        supportsOutput = true
        supportsInput = true
    } else if (name.indexOf("pro-audio") >= 0 || name.indexOf("pro audio") >= 0) {
        supportsOutput = true
        supportsInput = true
    } else if (name.indexOf("output") >= 0) {
        supportsOutput = true
        supportsInput = false
    } else if (name.indexOf("input") >= 0) {
        supportsOutput = false
        supportsInput = true
    } else {
        // Unknown schemes are assumed duplex; the profile classes usually make
        // this fallback unnecessary.
        supportsOutput = true
        supportsInput = true
    }

    return { supportsOutput: supportsOutput, supportsInput: supportsInput }
}

function directionOf(flags) {
    if (flags.supportsOutput && flags.supportsInput)
        return "duplex"
    if (flags.supportsOutput)
        return "output"
    if (flags.supportsInput)
        return "input"
    return "off"
}

function directionLabel(direction) {
    if (direction === "duplex")
        return "Duplex"
    if (direction === "output")
        return "Output"
    if (direction === "input")
        return "Input"
    return "Off"
}

function categoryFor(text, direction) {
    var t = toStr(text).toLowerCase()
    if (t.indexOf("bluetooth") >= 0 || t.indexOf("bluez") >= 0 ||
        t.indexOf("a2dp") >= 0 || t.indexOf("hfp") >= 0 ||
        t.indexOf("handsfree") >= 0)
        return "wireless"
    // Digital transports win over generic "analog" hints: ALSA often reports
    // audio-card-analog even for HDMI outputs.
    if (t.indexOf("hdmi") >= 0 || t.indexOf("displayport") >= 0 ||
        t.indexOf("display port") >= 0 || t.indexOf("spdif") >= 0 ||
        t.indexOf("iec958") >= 0)
        return "digital"
    // "Digital Microphone" is an analog input whose name contains digital.
    if (t.indexOf("analog") >= 0 || t.indexOf("analogue") >= 0 ||
        t.indexOf("speaker") >= 0 || t.indexOf("headphone") >= 0 ||
        t.indexOf("line") >= 0 || t.indexOf("mic") >= 0 ||
        t.indexOf("microphone") >= 0 || t.indexOf("aux") >= 0 ||
        t.indexOf("jack") >= 0)
        return "analog"
    if (t.indexOf("digital") >= 0 || t.indexOf("usb") >= 0)
        return "digital"
    return "other"
}

function groupTitle(direction, category) {
    if (category === "profile")
        return direction === "output" ? "Output mode" : "Input mode"

    if (direction === "output") {
        if (category === "analog")
            return "Analog output"
        if (category === "digital")
            return "Digital output"
        if (category === "wireless")
            return "Wireless output"
        return "Output"
    }

    if (category === "analog")
        return "Analog input"
    if (category === "digital")
        return "Digital input"
    if (category === "wireless")
        return "Wireless input"
    return "Input"
}

function groupIcon(direction, category) {
    if (category === "profile")
        return "settings.svg"
    if (direction === "output") {
        if (category === "digital")
            return "transmit.svg"
        if (category === "wireless")
            return "bluetooth.svg"
        return "volume.svg"
    }
    if (category === "digital")
        return "receive.svg"
    return "mic.svg"
}

function isAudioNode(obj) {
    if (!obj || obj.type !== "PipeWire:Interface:Node")
        return false
    var mc = toStr(propsOf(obj)["media.class"])
    return mc === "Audio/Sink" || mc === "Audio/Source"
}

function isAudioCard(obj) {
    if (!obj || obj.type !== "PipeWire:Interface:Device")
        return false
    var mc = toStr(propsOf(obj)["media.class"])
    if (mc !== "Audio/Device")
        return false
    var params = paramsOf(obj)
    return asArray(params.EnumProfile).length > 0 ||
           asArray(params.Profile).length > 0 ||
           asArray(params.EnumRoute).length > 0
}

function nodeDirection(node) {
    var mc = toStr(propsOf(node)["media.class"])
    if (mc === "Audio/Sink")
        return "output"
    if (mc === "Audio/Source")
        return "input"
    return ""
}

function nodeCardId(node) {
    var props = propsOf(node)
    return toInt(props["device.id"], -1)
}

function nodeRouteDevice(node) {
    var props = propsOf(node)
    return toInt(props["card.profile.device"], -1)
}

function nodeName(node) {
    var props = propsOf(node)
    return toStr(props["node.name"] || props["object.path"] || "")
}

function nodeLabel(node) {
    var props = propsOf(node)
    // Prefer the profile description (Speaker, HDMI / DisplayPort 1, Digital
    // Microphone). `node.nick` may be a monitor model such as "LG ULTRAGEAR".
    return translate(
        props["device.profile.description"] ||
        props["node.nick"] ||
        props["node.description"] ||
        props["node.name"] ||
        "Audio")
}

function nodeSearchText(node) {
    var props = propsOf(node)
    return [
        props["node.nick"],
        props["device.profile.description"],
        props["node.description"],
        props["node.name"]
    ].filter(function (part) { return toStr(part) !== "" }).join(" ")
}

function metadataValueName(value) {
    if (typeof value === "string") {
        var s = value.trim()
        if (s.charAt(0) === "{") {
            try {
                var parsed = JSON.parse(s)
                return toStr(parsed.name || parsed["node.name"])
            } catch (e) {
                return ""
            }
        }
        return s
    }
    if (value && typeof value === "object")
        return toStr(value.name || value["node.name"])
    return ""
}

function readDefaults(dump, nodes) {
    var defaults = {
        sinkName: "",
        sourceName: "",
        sinkNodeId: -1,
        sourceNodeId: -1
    }

    for (var i = 0; i < dump.length; i++) {
        var obj = dump[i]
        if (!obj || obj.type !== "PipeWire:Interface:Metadata")
            continue
        var props = propsOf(obj)
        if (toStr(props["metadata.name"]) !== "default")
            continue
        var metadata = asArray(obj.metadata)
        for (var j = 0; j < metadata.length; j++) {
            var item = metadata[j]
            if (!item)
                continue
            if (item.key === "default.audio.sink")
                defaults.sinkName = metadataValueName(item.value)
            else if (item.key === "default.audio.source")
                defaults.sourceName = metadataValueName(item.value)
        }
    }

    for (var n = 0; n < nodes.length; n++) {
        var node = nodes[n]
        var name = nodeName(node)
        if (defaults.sinkName !== "" && name === defaults.sinkName)
            defaults.sinkNodeId = toInt(node.id)
        if (defaults.sourceName !== "" && name === defaults.sourceName)
            defaults.sourceNodeId = toInt(node.id)
    }

    return defaults
}

function activeProfileIndex(params) {
    var active = asArray(params.Profile)[0]
    return active ? toInt(active.index, -1) : -1
}

function findRoute(routes, direction, routeDevice) {
    for (var i = 0; i < routes.length; i++) {
        var route = routes[i]
        if (route.direction !== direction)
            continue
        for (var j = 0; j < route.devices.length; j++) {
            if (route.devices[j] === routeDevice)
                return route
        }
    }
    return null
}

function findRouteByIndex(routes, direction, routeIndex) {
    for (var i = 0; i < routes.length; i++) {
        if (routes[i].direction === direction && routes[i].index === routeIndex)
            return routes[i]
    }
    return null
}

function routeProfileLabel(card, route) {
    if (!route || !route.profiles.length)
        return ""
    for (var i = 0; i < card.profiles.length; i++) {
        if (card.profiles[i].index === route.profiles[0])
            return card.profiles[i].label
    }
    return ""
}

function makeDeviceOption(card, node, route, direction, category, defaults, activeProfile) {
    var nodeId = node ? toInt(node.id) : -1
    var routeDevice = node ? nodeRouteDevice(node) : (route && route.devices.length ? route.devices[0] : -1)
    var label = route && !node ? route.label : (node ? nodeLabel(node) : "Audio")
    var name = node ? nodeName(node) : ""
    var available = route ? route.available : "yes"
    var requiresProfileChange = false
    if (route && activeProfile >= 0)
        requiresProfileChange = route.profiles.indexOf(activeProfile) < 0

    var active = false
    if (node) {
        active = direction === "output"
            ? defaults.sinkName !== "" && defaults.sinkName === name
            : defaults.sourceName !== "" && defaults.sourceName === name
    }

    var subtitle = ""
    if (available === "no")
        subtitle = "Unavailable"
    else if (active)
        subtitle = "Default"
    else if (requiresProfileChange) {
        var profileLabel = routeProfileLabel(card, route)
        subtitle = profileLabel !== ""
            ? "Requires profile: " + profileLabel
            : "Requires profile change"
    } else
        subtitle = groupTitle(direction, category)

    if (available === "unknown" && !active)
        subtitle += (subtitle !== "" ? " · " : "") + "Unverified"

    // For digital outputs the node nick is often the monitor model; show it as
    // useful context (e.g. "Salida digital · LG ULTRAGEAR").
    if (node && category === "digital") {
        var monitorNick = toStr(propsOf(node)["node.nick"])
        if (monitorNick !== "" &&
            !/hdmi|displayport|output/i.test(monitorNick) &&
            label.toLowerCase().indexOf(monitorNick.toLowerCase()) < 0)
            subtitle += (subtitle !== "" ? " · " : "") + monitorNick
    }

    var kind = node
        ? (direction === "output" ? "sink" : "source")
        : (direction === "output" ? "output-route" : "input-route")

    return {
        key: toStr(card.id) + ":" + direction + ":" +
             (routeDevice >= 0 ? "route:" + routeDevice : "node:" + nodeId),
        kind: kind,
        direction: direction,
        cardId: card.id,
        cardName: card.description,
        nodeId: nodeId,
        nodeName: name,
        label: label,
        rawLabel: route ? (route.description || route.name) : (node ? nodeSearchText(node) : ""),
        subtitle: subtitle,
        badge: requiresProfileChange ? "Profile"
            : (available === "unknown" && !active ? "?" : ""),
        icon: groupIcon(direction, category),
        category: category,
        available: available,
        active: active,
        requiresProfileChange: requiresProfileChange,
        routeIndex: route ? route.index : -1,
        routeDevice: routeDevice,
        routeProfiles: route ? route.profiles.slice() : [],
        routeDescription: route ? route.description : "",
        profileIndex: -1,
        profileName: "",
        priority: route ? route.priority : 0
    }
}

function buildDeviceOptions(card, nodes, routes, direction, defaults, activeProfile) {
    var options = []
    var usedRouteDevices = {}
    var usedNodes = {}

    for (var i = 0; i < nodes.length; i++) {
        var node = nodes[i]
        if (nodeDirection(node) !== direction)
            continue

        var routeDevice = nodeRouteDevice(node)
        var route = routeDevice >= 0 ? findRoute(routes, direction, routeDevice) : null
        var search = nodeSearchText(node) + " " + card.description + " " +
                     (route ? route.description : "")
        var category = categoryFor(search, direction)

        // Two nodes on the same route device are unusual; keep the first one.
        if (routeDevice >= 0 && usedNodes["d" + routeDevice])
            continue
        if (routeDevice >= 0)
            usedNodes["d" + routeDevice] = true

        options.push(makeDeviceOption(card, node, route, direction, category,
                                      defaults, activeProfile))
        if (routeDevice >= 0)
            usedRouteDevices["d" + routeDevice] = true
    }

    // Routes without a currently active node still belong in the UI: they are
    // how a user selects Headphones, HDMI, etc. before the profile exists.
    for (var r = 0; r < routes.length; r++) {
        var routeEntry = routes[r]
        if (routeEntry.direction !== direction)
            continue
        var devices = routeEntry.devices.length ? routeEntry.devices : [routeEntry.index]
        for (var d = 0; d < devices.length; d++) {
            var routeDev = devices[d]
            if (usedRouteDevices["d" + routeDev])
                continue
            var routeCategory = categoryFor(
                routeEntry.description + " " + routeEntry.name + " " +
                card.description, direction)
            options.push(makeDeviceOption(card, null, routeEntry, direction,
                                          routeCategory, defaults, activeProfile))
            usedRouteDevices["d" + routeDev] = true
        }
    }

    return options
}

function profileShortLabel(profile) {
    var label = toStr(profile && profile.label)
    var lower = label.toLowerCase()

    if (lower === "desactivado" || lower === "off" ||
        (profile && profile.direction === "off"))
        return "Off"
    if (lower.indexOf("pro audio") >= 0)
        return "Pro Audio"
    if (lower.indexOf("a2dp") >= 0)
        return "A2DP"
    if (lower.indexOf("hsp") >= 0 || lower.indexOf("hfp") >= 0 ||
        lower.indexOf("headset") >= 0)
        return "HFP"

    var base = label.replace(/\s*\(.*\)\s*$/, "").trim()
    if (label.indexOf("Headphones") >= 0)
        return base + " Headphones"
    if (label.indexOf("Speaker") >= 0)
        return base + " Speakers"
    if (label.indexOf("HDMI") >= 0 && base.toLowerCase().indexOf("hdmi") < 0)
        return base + " HDMI"
    if (lower.indexOf("duplex") >= 0)
        return base.indexOf("Duplex") >= 0 ? base : base + " Duplex"
    if (base.length > 22)
        return base.substring(0, 21) + "…"
    return base
}

function makeProfileOption(card, profile) {
    return {
        key: toStr(card.id) + ":profile:" + profile.index,
        kind: profile.direction === "off" ? "off-profile"
            : profile.direction === "duplex" ? "duplex-profile"
            : profile.direction === "output" ? "output-profile"
            : "input-profile",
        direction: "profile",
        cardId: card.id,
        cardName: card.description,
        nodeId: -1,
        nodeName: "",
        label: profile.label,
        shortLabel: profileShortLabel(profile),
        rawLabel: profile.rawLabel,
        subtitle: profile.directionLabel +
            (profile.isActive ? " · Active" : "") +
            (profile.available === "unknown" ? " · Unverified" : ""),
        badge: profile.directionLabel,
        icon: "settings.svg",
        category: "profile",
        available: profile.available,
        active: profile.isActive,
        requiresProfileChange: !profile.isActive,
        routeIndex: -1,
        routeDevice: -1,
        routeProfiles: [],
        routeDescription: "",
        profileIndex: profile.index,
        profileName: profile.name,
        priority: profile.priority
    }
}

function buildProfileOptions(card, profiles) {
    var options = []
    for (var i = 0; i < profiles.length; i++)
        options.push(makeProfileOption(card, profiles[i]))
    return options
}

function addGroups(groups, options, direction) {
    var order = ["analog", "digital", "wireless", "other", "profile"]
    for (var i = 0; i < order.length; i++) {
        var category = order[i]
        var list = []
        for (var j = 0; j < options.length; j++) {
            if (options[j].category === category)
                list.push(options[j])
        }
        if (list.length === 0)
            continue
        list.sort(function (a, b) {
            if (a.priority !== b.priority)
                return a.priority - b.priority
            return toStr(a.label).localeCompare(toStr(b.label))
        })
        groups.push({
            id: direction + "-" + category,
            title: groupTitle(direction, category),
            icon: groupIcon(direction, category),
            direction: direction,
            category: category,
            options: list
        })
    }
}

function buildGroups(card) {
    var groups = []
    addGroups(groups, card.outputs, "output")
    addGroups(groups, card.inputs, "input")
    if (card.profileOptions.length > 0) {
        groups.push({
            id: "profiles",
            title: "Card profiles",
            icon: "settings.svg",
            direction: "profile",
            category: "profile",
            options: card.profileOptions
        })
    }
    return groups
}

function buildCard(cardObj, nodes, defaults) {
    var props = propsOf(cardObj)
    var params = paramsOf(cardObj)
    var id = toInt(cardObj.id)
    var description = toStr(
        props["device.description"] ||
        props["device.nick"] ||
        props["device.name"] ||
        "Audio card")
    var nick = toStr(props["device.nick"])
    var name = toStr(props["device.name"])

    var rawProfiles = asArray(params.EnumProfile)
    if (rawProfiles.length === 0)
        rawProfiles = asArray(params.Profile)

    var activeIndex = activeProfileIndex(params)
    var profiles = []

    for (var i = 0; i < rawProfiles.length; i++) {
        var raw = rawProfiles[i]
        if (!raw)
            continue
        var flags = profileFlags(raw)
        var direction = directionOf(flags)
        var rawLabel = toStr(raw.description || raw.name)
        profiles.push({
            index: toInt(raw.index),
            name: toStr(raw.name),
            description: toStr(raw.description),
            available: toStr(raw.available || "yes"),
            priority: toInt(raw.priority, 0),
            supportsOutput: flags.supportsOutput,
            supportsInput: flags.supportsInput,
            direction: direction,
            directionLabel: directionLabel(direction),
            label: translate(rawLabel),
            rawLabel: rawLabel,
            isActive: toInt(raw.index) === activeIndex
        })
    }

    var rawRoutes = asArray(params.EnumRoute)
    var routes = []
    for (var r = 0; r < rawRoutes.length; r++) {
        var rawRoute = rawRoutes[r]
        if (!rawRoute)
            continue
        var rawDirection = toStr(rawRoute.direction).toLowerCase()
        var routeDirection = rawDirection === "output" ? "output"
            : rawDirection === "input" ? "input" : ""
        if (routeDirection === "")
            continue
        routes.push({
            index: toInt(rawRoute.index),
            direction: routeDirection,
            name: toStr(rawRoute.name),
            description: toStr(rawRoute.description),
            available: toStr(rawRoute.available || "yes"),
            priority: toInt(rawRoute.priority, 0),
            profiles: asArray(rawRoute.profiles).map(function (v) { return toInt(v) }),
            devices: asArray(rawRoute.devices).map(function (v) { return toInt(v) }),
            label: translate(rawRoute.description || rawRoute.name)
        })
    }

    var cardNodes = []
    for (var n = 0; n < nodes.length; n++) {
        if (nodeCardId(nodes[n]) === id)
            cardNodes.push(nodes[n])
    }

    var card = {
        id: id,
        name: name,
        nick: nick,
        description: description,
        activeProfileIndex: activeIndex,
        activeProfile: null,
        profiles: profiles,
        routes: routes,
        outputs: [],
        inputs: [],
        profileOptions: [],
        groups: [],
        capabilities: {}
    }

    for (var p = 0; p < profiles.length; p++) {
        if (profiles[p].isActive) {
            card.activeProfile = profiles[p]
            break
        }
    }

    card.outputs = buildDeviceOptions(card, cardNodes, routes, "output",
                                      defaults, activeIndex)
    card.inputs = buildDeviceOptions(card, cardNodes, routes, "input",
                                     defaults, activeIndex)
    card.profileOptions = buildProfileOptions(card, profiles)

    // On cards without UCM routes the output/input-only profiles themselves are
    // the selectable modes. On route-based cards the routes are more specific
    // and the raw profiles remain available in "Perfiles de tarjeta".
    var hasOutputRoutes = routes.some(function (route) {
        return route.direction === "output"
    })
    var hasInputRoutes = routes.some(function (route) {
        return route.direction === "input"
    })

    if (!hasOutputRoutes) {
        for (var op = 0; op < profiles.length; op++) {
            var outProfile = profiles[op]
            if (!outProfile.supportsOutput || outProfile.supportsInput)
                continue
            card.outputs.push(makeModeOption(card, outProfile, "output"))
        }
        // Some cards (e.g. a Bluetooth headset on A2DP) expose no output nodes
        // until a duplex profile is selected. Offer that profile as a mode.
        if (card.outputs.length === 0) {
            for (var od = 0; od < profiles.length; od++) {
                var outDuplex = profiles[od]
                if (outDuplex.direction !== "duplex")
                    continue
                card.outputs.push(makeModeOption(card, outDuplex, "output"))
            }
        }
    }
    if (!hasInputRoutes) {
        for (var ip = 0; ip < profiles.length; ip++) {
            var inProfile = profiles[ip]
            if (!inProfile.supportsInput || inProfile.supportsOutput)
                continue
            card.inputs.push(makeModeOption(card, inProfile, "input"))
        }
        // Likewise, a duplex profile may be the only way to get an input on a
        // card that currently has no source nodes (HSP/HFP, for example).
        if (card.inputs.length === 0) {
            for (var idp = 0; idp < profiles.length; idp++) {
                var inDuplex = profiles[idp]
                if (inDuplex.direction !== "duplex")
                    continue
                card.inputs.push(makeModeOption(card, inDuplex, "input"))
            }
        }
    }

    var outputProfiles = profiles.filter(function (profile) {
        return profile.direction === "output" && profile.available !== "no"
    })
    var inputProfiles = profiles.filter(function (profile) {
        return profile.direction === "input" && profile.available !== "no"
    })
    var duplexProfiles = profiles.filter(function (profile) {
        return profile.direction === "duplex" && profile.available !== "no"
    })

    var hasProfileOutputs = card.outputs.some(function (option) {
        return option.kind === "output-profile"
    })
    var hasDeviceOutputs = card.outputs.some(function (option) {
        return option.kind === "sink" || option.kind === "output-route"
    })
    var hasProfileInputs = card.inputs.some(function (option) {
        return option.kind === "input-profile"
    })
    var hasDeviceInputs = card.inputs.some(function (option) {
        return option.kind === "source" || option.kind === "input-route"
    })

    card.capabilities = {
        hasSeparateIOProfiles: outputProfiles.length > 0 && inputProfiles.length > 0,
        hasDuplexProfiles: duplexProfiles.length > 0,
        usesRoutes: routes.length > 0,
        supportsOutput: card.outputs.length > 0 ||
            profiles.some(function (profile) { return profile.supportsOutput }),
        supportsInput: card.inputs.length > 0 ||
            profiles.some(function (profile) { return profile.supportsInput }),
        outputMode: hasProfileOutputs && hasDeviceOutputs ? "both"
            : hasProfileOutputs ? "profiles"
            : hasDeviceOutputs ? "devices" : "none",
        inputMode: hasProfileInputs && hasDeviceInputs ? "both"
            : hasProfileInputs ? "profiles"
            : hasDeviceInputs ? "devices" : "none",
        outputCount: card.outputs.length,
        inputCount: card.inputs.length,
        profileCount: profiles.length
    }

    card.groups = buildGroups(card)
    return card
}

function makeModeOption(card, profile, direction) {
    var modeLabel = profile.direction === "duplex"
        ? "Input & output profile"
        : direction === "output" ? "Output profile" : "Input profile"
    return {
        key: toStr(card.id) + ":" + direction + "-profile:" + profile.index,
        kind: direction === "output" ? "output-profile" : "input-profile",
        direction: direction,
        cardId: card.id,
        cardName: card.description,
        nodeId: -1,
        nodeName: "",
        label: profile.label,
        shortLabel: profileShortLabel(profile),
        rawLabel: profile.rawLabel,
        subtitle: modeLabel + (profile.isActive ? " · Active" : ""),
        badge: profile.directionLabel,
        icon: "settings.svg",
        category: "profile",
        available: profile.available,
        active: profile.isActive,
        requiresProfileChange: !profile.isActive,
        routeIndex: -1,
        routeDevice: -1,
        routeProfiles: [],
        routeDescription: "",
        profileIndex: profile.index,
        profileName: profile.name,
        priority: profile.priority
    }
}

function buildVirtualCard(nodes, defaults) {
    var card = {
        id: "virtual",
        name: "virtual",
        nick: "",
        description: "Virtual devices",
        activeProfileIndex: -1,
        activeProfile: null,
        profiles: [],
        routes: [],
        outputs: [],
        inputs: [],
        profileOptions: [],
        groups: [],
        capabilities: {}
    }

    card.outputs = buildDeviceOptions(card, nodes, [], "output", defaults, -1)
    card.inputs = buildDeviceOptions(card, nodes, [], "input", defaults, -1)

    if (card.outputs.length === 0 && card.inputs.length === 0)
        return null

    card.capabilities = {
        hasSeparateIOProfiles: false,
        hasDuplexProfiles: false,
        usesRoutes: false,
        supportsOutput: card.outputs.length > 0,
        supportsInput: card.inputs.length > 0,
        outputMode: card.outputs.length > 0 ? "devices" : "none",
        inputMode: card.inputs.length > 0 ? "devices" : "none",
        outputCount: card.outputs.length,
        inputCount: card.inputs.length,
        profileCount: 0
    }

    card.groups = buildGroups(card)
    return card
}

function parseDump(dump) {
    var list = Array.isArray(dump) ? dump : asArray(dump)
    var nodes = []
    var cardObjects = []

    for (var i = 0; i < list.length; i++) {
        var obj = list[i]
        if (isAudioNode(obj))
            nodes.push(obj)
        else if (isAudioCard(obj))
            cardObjects.push(obj)
    }

    var defaults = readDefaults(list, nodes)
    var cards = []
    var cardIds = {}

    for (var c = 0; c < cardObjects.length; c++) {
        var card = buildCard(cardObjects[c], nodes, defaults)
        if (card.groups.length === 0)
            continue
        cards.push(card)
        cardIds[toStr(card.id)] = true
    }

    var orphanNodes = []
    for (var n = 0; n < nodes.length; n++) {
        if (!cardIds[toStr(nodeCardId(nodes[n]))])
            orphanNodes.push(nodes[n])
    }
    var virtualCard = buildVirtualCard(orphanNodes, defaults)
    if (virtualCard)
        cards.push(virtualCard)

    var outputs = []
    var inputs = []
    var profileOptions = []
    for (var k = 0; k < cards.length; k++) {
        var current = cards[k]
        for (var o = 0; o < current.outputs.length; o++)
            outputs.push(current.outputs[o])
        for (var inp = 0; inp < current.inputs.length; inp++)
            inputs.push(current.inputs[inp])
        for (var po = 0; po < current.profileOptions.length; po++)
            profileOptions.push(current.profileOptions[po])
    }

    return {
        version: 1,
        generatedAt: Date.now(),
        cards: cards,
        outputs: outputs,
        inputs: inputs,
        profileOptions: profileOptions,
        defaults: defaults
    }
}

function cardById(state, cardId) {
    if (!state || !state.cards)
        return null
    for (var i = 0; i < state.cards.length; i++) {
        if (toStr(state.cards[i].id) === toStr(cardId))
            return state.cards[i]
    }
    return null
}

function findProfile(card, profileIndex) {
    if (!card)
        return null
    for (var i = 0; i < card.profiles.length; i++) {
        if (card.profiles[i].index === profileIndex)
            return card.profiles[i]
    }
    return null
}

function chooseProfile(card, route, direction) {
    if (!card || !route)
        return null

    var candidates = []
    for (var i = 0; i < route.profiles.length; i++) {
        var profile = findProfile(card, route.profiles[i])
        if (profile && profile.available !== "no")
            candidates.push(profile)
    }
    if (candidates.length === 0)
        return null

    var active = card.activeProfile
    if (active && route.profiles.indexOf(active.index) >= 0)
        return active

    var duplex = candidates.filter(function (profile) {
        return profile.supportsOutput && profile.supportsInput
    })
    if (duplex.length > 0)
        candidates = duplex

    var directional = candidates.filter(function (profile) {
        return direction === "output" ? profile.supportsOutput : profile.supportsInput
    })
    if (directional.length > 0)
        candidates = directional

    candidates.sort(function (a, b) {
        if (a.priority !== b.priority)
            return b.priority - a.priority
        return a.index - b.index
    })
    return candidates[0]
}

function routeRank(route, direction) {
    var category = categoryFor(
        toStr(route.description) + " " + toStr(route.name), direction)
    if (category === "analog")
        return 0
    if (category === "other")
        return 1
    if (category === "digital")
        return 2
    return 3
}

// When a profile is selected we also want a deterministic default device. On
// UCM cards selecting the Headphones profile should not leave HDMI as default;
// if headphones are not plugged in, the unavailable route is skipped and the
// next best available output is used.
function chooseDefaultRouteForProfile(card, profile, direction) {
    var candidates = []
    for (var i = 0; i < card.routes.length; i++) {
        var route = card.routes[i]
        if (route.direction !== direction)
            continue
        if (route.profiles.indexOf(profile.index) < 0)
            continue
        if (route.available === "no")
            continue
        candidates.push(route)
    }
    if (candidates.length === 0)
        return null

    candidates.sort(function (a, b) {
        var rank = routeRank(a, direction) - routeRank(b, direction)
        if (rank !== 0)
            return rank
        if (a.priority !== b.priority)
            return a.priority - b.priority
        return a.index - b.index
    })

    var route = candidates[0]
    var device = route.devices.length > 0 ? route.devices[0] : route.index
    return { routeDevice: device, direction: direction }
}

function findNodeForRoute(state, cardId, routeDevice, direction) {
    var card = cardById(state, cardId)
    if (!card)
        return null
    var options = direction === "output" ? card.outputs : card.inputs
    for (var i = 0; i < options.length; i++) {
        var option = options[i]
        if (option.routeDevice === routeDevice && option.nodeId >= 0) {
            return {
                nodeId: option.nodeId,
                nodeName: option.nodeName,
                label: option.label
            }
        }
    }
    return null
}

function planSelection(state, option) {
    if (!option)
        return { error: "Invalid option" }
    if (option.available === "no")
        return { error: "This option is unavailable" }
    if (option.active)
        return { error: "" }

    if (option.kind === "sink" || option.kind === "source") {
        if (option.nodeId < 0)
            return { error: "Device not found" }
        return {
            setDefault: {
                nodeId: option.nodeId,
                nodeName: option.nodeName
            }
        }
    }

    if (option.kind === "output-profile" ||
        option.kind === "input-profile" ||
        option.kind === "duplex-profile" ||
        option.kind === "off-profile") {
        var profilePlan = {
            setProfile: {
                cardId: option.cardId,
                index: option.profileIndex
            }
        }
        var profileCard = cardById(state, option.cardId)
        if (profileCard) {
            var selectedProfile = findProfile(profileCard, option.profileIndex)
            if (selectedProfile) {
                var direction = selectedProfile.supportsOutput ? "output" : "input"
                var defaultRoute = chooseDefaultRouteForProfile(
                    profileCard, selectedProfile, direction)
                if (defaultRoute) {
                    profilePlan.thenDefaultBy = {
                        cardId: profileCard.id,
                        routeDevice: defaultRoute.routeDevice,
                        direction: defaultRoute.direction
                    }
                }
            }
        }
        return profilePlan
    }

    if (option.kind === "output-route" || option.kind === "input-route") {
        var card = cardById(state, option.cardId)
        if (!card)
            return { error: "Audio card not found" }

        var direction = option.kind === "output-route" ? "output" : "input"

        if (option.nodeId >= 0 && !option.requiresProfileChange) {
            return {
                setDefault: {
                    nodeId: option.nodeId,
                    nodeName: option.nodeName
                }
            }
        }

        var route = findRoute(card.routes, direction, option.routeDevice)
        if (!route && option.routeIndex >= 0)
            route = findRouteByIndex(card.routes, direction, option.routeIndex)
        if (!route)
            return { error: "Audio route not found" }

        var profile = chooseProfile(card, route, direction)
        if (!profile)
            return { error: "No available profile for this route" }

        if (profile.isActive) {
            return {
                thenDefaultBy: {
                    cardId: card.id,
                    routeDevice: option.routeDevice,
                    direction: direction
                }
            }
        }

        return {
            setProfile: {
                cardId: card.id,
                index: profile.index
            },
            thenDefaultBy: {
                cardId: card.id,
                routeDevice: option.routeDevice,
                direction: direction
            }
        }
    }

    return { error: "Unsupported option type" }
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        parseDump: parseDump,
        planSelection: planSelection,
        findNodeForRoute: findNodeForRoute,
        translate: translate,
        _internal: {
            profileFlags: profileFlags,
            categoryFor: categoryFor,
            directionOf: directionOf
        }
    }
}
