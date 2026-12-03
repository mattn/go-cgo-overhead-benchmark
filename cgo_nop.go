package main

/*
#include <stdlib.h>

static void nop(void) {}

static char* my_getenv(const char* key) {
  return getenv(key);
}
*/
import "C"

import (
	"unsafe"
)

// CgoNop calls an empty C function once. It measures the bare cost of a
// single Go -> C -> Go transition.
func CgoNop() {
	C.nop()
}

// CgoGetenv performs a small but realistic sequence of three cgo calls:
// C.CString (malloc + copy), getenv(3), and free(3).
func CgoGetenv() {
	key := C.CString("PATH")
	defer C.free(unsafe.Pointer(key))

	C.my_getenv(key)
}
