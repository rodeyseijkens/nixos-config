// Hides the panel Hex shows for a finished meeting, which the Quickshell bar
// shows itself. Hex has no setting for it, and Hyprland's layer rules can't
// hide a layer.
//
// Hex shows that panel in the same layer as its reminders and its prompts about
// a recording it started or a call that ended, and changes the layer's size
// between them. Only the finished meeting is 260x409 (RECORDING_WINDOW in Hex's
// src/rune_ui/meeting_capsules/metrics.rs); the others are wider and lower. If
// a Hex release changes that size, the panel shows again.

#include <hyprland/src/desktop/view/LayerSurface.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopTimer.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/protocols/LayerShell.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>

#include <chrono>
#include <stdexcept>

namespace {
    // Hyprland neither draws a blocked view nor gives it clicks. This bit is
    // none of Hyprland's own reasons, so Hyprland never clears it.
    constexpr auto      HIDDEN = static_cast<Desktop::View::eFocusBlockReason>(1 << 7);

    PHLLSREF            hexLayer;
    CHyprSignalListener opened;
    CHyprSignalListener committed;
    SP<CEventLoopTimer> frameTimer;

    void update() {
        const auto layer = hexLayer.lock();
        if (!layer)
            return;
        const bool hide = layer->m_geometry.w == 260 && layer->m_geometry.h == 409;
        if (hide != layer->isInputBlockedReasonAnyOf(HIDDEN)) {
            layer->setInputBlocked(HIDDEN, hide);
            // The pointer keeps what it is on until it moves.
            g_pInputManager->simulateMouseMovement();
        }
        if (hide && !frameTimer->armed())
            frameTimer->updateTimeout(std::chrono::milliseconds(100));
    }

    // Hyprland asks only what it draws for a next frame. Hex waits for that
    // before it closes the panel or turns the layer into a prompt.
    void askForFrame() {
        const auto layer = hexLayer.lock();
        if (layer && layer->resource())
            layer->resource()->frame(Time::steadyNow());
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE) {
    // A Hyprland of another build may lay out its classes differently.
    if (std::string{__hyprland_api_get_hash()} != __hyprland_api_get_client_hash())
        throw std::runtime_error("hex-popup was built for another Hyprland");

    frameTimer = makeShared<CEventLoopTimer>(std::nullopt, [](SP<CEventLoopTimer> timer, void*) {
        timer->updateTimeout(std::nullopt);
        askForFrame();
    }, nullptr);
    g_pEventLoopManager->addTimer(frameTimer);

    opened = Event::bus()->m_events.layer.opened.listen([](const PHLLS& layer) {
        if (layer->m_namespace != "Hex meeting")
            return;
        hexLayer  = layer;
        committed = layer->m_layerSurface->m_events.commit.listen(update);
        update();
    });

    return {"hex-popup", "Hides Hex's finished-meeting panel", "rodey", "1"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    opened.reset();
    committed.reset();
    g_pEventLoopManager->removeTimer(frameTimer);
    frameTimer.reset();
    if (const auto layer = hexLayer.lock())
        layer->setInputBlocked(HIDDEN, false);
}
