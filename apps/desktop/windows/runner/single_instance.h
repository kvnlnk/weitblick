#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

// Weitblick runs once per session. A second start only tells the running
// instance to show itself, or, with --quit, to end (the installer does that
// before it replaces or removes the files).

// What a second start asks for, sent as the WPARAM of InstanceMessage().
enum class InstanceRequest : WPARAM { kActivate = 0, kQuit = 1 };

// The window message a second start sends to the running instance.
UINT InstanceMessage();

// Claims this session for the process. Returns false if another instance
// runs. The claim ends with the process.
bool ClaimSingleInstance();

// Passes |request| on to the running instance. For kQuit it waits until that
// instance has ended; returns false if it has not after a few seconds.
bool SendToRunningInstance(InstanceRequest request);

#endif  // RUNNER_SINGLE_INSTANCE_H_
