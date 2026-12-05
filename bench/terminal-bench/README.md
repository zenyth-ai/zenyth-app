# Terminal-Bench 2.0

How to run [Terminal-Bench 2.0](https://www.tbench.ai/) (89 tasks)
through Harbor and Zenyth's Harbor agent (`scripts/harbor`), one trial per
task, on one 4-CPU host without KVM. The fair figure leaves out the tasks the
reference solution cannot pass in this container and counts a pass that looked
up its own task as a fail.

No Zenyth runs are published yet. Run it yourself with `scripts/harbor`.
