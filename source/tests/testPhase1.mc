import Toybox.Activity;
import Toybox.Lang;
import Toybox.Test;

(:test)
function testClimbTrackerNegativeDistanceReset(logger as Test.Logger) as Boolean {
    var ct = new ClimbTracker();
    ct.processAutoReset(5.0f, 100.0f);
    ct.processAutoReset(5.0f, 110.0f); // enters PENDING_CLIMB
    ct.processAutoReset(5.0f, 145.0f); // enters ACTIVE_CLIMB (35m >= 30m)
    ct.processAutoReset(6.0f, 160.0f); // samples climb
    Test.assertMessage(ct.currentClimbMaxGrade == 6.0f, "Expected max grade 6.0");

    // Distance jumps backward (lap/activity reset)
    ct.processAutoReset(0.0f, 10.0f);
    ct.processAutoReset(0.0f, 70.0f); // 60m flat >= 50m -> back to FLAT
    ct.processAutoReset(4.0f, 110.0f); // enters PENDING_CLIMB
    ct.processAutoReset(4.5f, 145.0f); // 35m >= 30m -> ACTIVE_CLIMB & resets stats
    ct.processAutoReset(4.5f, 160.0f); // records 4.5f sample
    Test.assertMessage(
        ct.currentClimbMaxGrade == 4.5f,
        "Climb max grade should reset cleanly after distance jump"
    );
    return true;
}

(:test)
function testNormalizedPowerResetAcrossRides(logger as Test.Logger) as Boolean {
    var metrics = new WhatMetrics();
    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    info.currentPower = 300;
    for (var i = 0; i < 32; i++) {
        metrics.compute(info);
    }
    Test.assertMessage(metrics.getNormalizedPower() == 300, "Expected NP=300");

    info.timerState = Activity.TIMER_STATE_OFF;
    info.currentPower = 0;
    metrics.compute(info);
    Test.assertMessage(metrics.getNormalizedPower() == 0, "Expected NP=0 on stop");

    info.timerState = Activity.TIMER_STATE_ON;
    info.currentPower = 150;
    for (var i = 0; i < 32; i++) {
        metrics.compute(info);
    }
    Test.assertMessage(
        metrics.getNormalizedPower() == 150,
        "Expected fresh NP=150 on second ride, got " + metrics.getNormalizedPower()
    );
    return true;
}

(:test)
function testHiitZeroCountdownTransitions(logger as Test.Logger) as Boolean {
    var hiit = new WhatHiitt();
    hiit.setMode(WhatHiitt.HiitAlwaysOn);
    hiit.setSound(WhatHiitt.NoSound);
    hiit.setStartOnPerc(150);
    hiit.setStopOnPerc(100);
    hiit.setStartCountDownSeconds(0);
    hiit.setStopCountDownSeconds(0);

    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    info.currentSpeed = 5.0f;
    info.currentCadence = 90;

    hiit.compute(info, 160, 400); // InActive -> WarmingUp
    hiit.compute(info, 160, 400); // WarmingUp -> Active (with 0s countdown)
    Test.assertMessage(
        hiit.getHistStatusAsString().equals("active"),
        "Expected active state, got " + hiit.getHistStatusAsString()
    );

    hiit.compute(info, 50, 120); // Active -> CoolingDown
    hiit.compute(info, 50, 120); // CoolingDown -> InActive (with 0s countdown)
    Test.assertMessage(
        hiit.getHistStatusAsString().equals("--"),
        "Expected inactive state, got " + hiit.getHistStatusAsString()
    );
    return true;
}
