set pagination off
# Stop before recursive Windows exception dispatch exhausts the stack.
start
set language c
break 'ntdll!RtlRaiseStatus'
continue
info files
info sharedlibrary
thread apply all bt 200
info registers
x/12i $pc
