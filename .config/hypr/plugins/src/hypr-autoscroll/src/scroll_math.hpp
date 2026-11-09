#pragma once

#include <algorithm>
#include <cmath>

namespace Autoscroll {

    inline constexpr double DEFAULT_DEAD_ZONE    = 18.0;
    inline constexpr double DEFAULT_SENSITIVITY  = 0.15;
    inline constexpr double DEFAULT_ACCELERATION = 1.22;
    inline constexpr double DEFAULT_MAX_SPEED    = 1100.0;

    struct ScrollCurve {
        double deadZone     = DEFAULT_DEAD_ZONE;
        double sensitivity  = DEFAULT_SENSITIVITY;
        double acceleration = DEFAULT_ACCELERATION;
        double maxSpeed     = DEFAULT_MAX_SPEED;
    };

    [[nodiscard]] inline double velocityForDisplacement(const double displacement, const ScrollCurve& curve,
                                                        const double windowSpan = 1000.0) {
        const double distance = std::abs(displacement);

        if (distance <= curve.deadZone || curve.sensitivity <= 0.0 || curve.maxSpeed <= 0.0) {
            return 0.0;
        }

        const double clampedSpan     = std::clamp(windowSpan, 200.0, 3000.0);
        const double scaleFactor     = 1000.0 / clampedSpan;
        const double outsideDeadZone = (distance - curve.deadZone) * scaleFactor;
        const double speed =
            std::min(curve.maxSpeed, curve.sensitivity * std::pow(outsideDeadZone, std::max(0.0, curve.acceleration)));

        return std::copysign(speed, displacement);
    }

    [[nodiscard]] inline double deltaForFrame(const double displacement, const double elapsedSeconds,
                                              const ScrollCurve& curve, const double windowSpan = 1000.0) {
        if (elapsedSeconds <= 0.0)
            return 0.0;

        return velocityForDisplacement(displacement, curve, windowSpan) * elapsedSeconds;
    }

} // namespace Autoscroll
