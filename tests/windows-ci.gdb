set pagination off
set breakpoint pending on
# Stop before recursive Windows exception dispatch exhausts the stack.
break RtlRaiseStatus
run
info files
info sharedlibrary
thread apply all bt 200
info registers
x/12i $pc
