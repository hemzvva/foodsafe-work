/// What the App needs of the alarm coordinator (ARCHITECTURE §4): run the plan
/// now, start and stop the listeners on the system's update streams.
///
/// The real type is `AlarmCoordinator`; a debug build wires a fake instead.
public protocol AlarmRunning: Sendable {
    /// Runs the plan, or marks one more run when a run is already going.
    func run() async

    /// Starts the listeners on the system's update streams (§5.4).
    func start() async

    /// Stops the listeners; a run already going finishes.
    func stop() async
}
