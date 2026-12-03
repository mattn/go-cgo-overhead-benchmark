# go-cgo-overhead-benchmark

**TL;DR: one cgo call costs about 30% less in Go 1.26 than in Go 1.25 (32 ns → 22 ns).**

A tiny benchmark that shows how much cheaper **cgo calls** became in **Go 1.26**,
and that the improvement carries over to Go 1.27 and the development tree.

[日本語は下にあります](#日本語)

## Result

Time per operation (lower is better). Percentages are relative to Go 1.25.

| Benchmark | Go 1.25.14 | Go 1.26.11 | Go 1.27.4 | tip (go1.28-devel) |
|---|---:|---:|---:|---:|
| `CgoNop` (1 cgo call) | 31.93 ns | **22.20 ns** (-30.5%) | **21.66 ns** (-32.2%) | **22.48 ns** (-29.6%) |
| `CgoGetenv` (3 cgo calls + malloc/free) | 168.2 ns | **134.7 ns** (-19.9%) | **131.6 ns** (-21.7%) | **135.3 ns** (-19.5%) |
| geomean | 73.27 ns | 54.68 ns (-25.4%) | 53.38 ns (-27.1%) | 55.17 ns (-24.7%) |

A single Go → C → Go round trip went from about **32 ns to 22 ns (-30%)**.
Go 1.27 and tip are within noise of Go 1.26: the gain arrived in 1.26 and has stayed.

tip is `go1.28-devel_c0be467486` (2026-10-20). Every result is the median of 10 runs,
with p=0.000 against Go 1.25 according to benchstat.

<details>
<summary>Raw benchstat output</summary>

```
goos: linux
goarch: amd64
pkg: cgofaster
cpu: AMD Ryzen 7 7735HS with Radeon Graphics
             │ go1.25.log  │             go1.26.log              │             go1.27.log              │              gotip.log              │
             │   sec/op    │   sec/op     vs base                │   sec/op     vs base                │   sec/op     vs base                │
CgoNop-16      31.93n ± 2%   22.20n ± 1%  -30.48% (p=0.000 n=10)   21.66n ± 2%  -32.17% (p=0.000 n=10)   22.48n ± 3%  -29.57% (p=0.000 n=10)
CgoGetenv-16   168.2n ± 2%   134.7n ± 3%  -19.89% (p=0.000 n=10)   131.6n ± 1%  -21.74% (p=0.000 n=10)   135.3n ± 2%  -19.51% (p=0.000 n=10)
geomean        73.27n        54.68n       -25.37%                  53.38n       -27.14%                  55.17n       -24.71%
```

</details>

Environment: AMD Ryzen 7 7735HS, Ubuntu 24.04 on WSL2 (kernel 6.18), gcc 13.3.0, `CGO_ENABLED=1`.

## What is measured

| Benchmark | What it does |
|---|---|
| `BenchmarkCgoNop` | Calls an empty C function (`static void nop(void) {}`) once. The pure cost of one cgo call. |
| `BenchmarkCgoGetenv` | `C.CString("PATH")` → `getenv(3)` → `C.free`. Three cgo calls plus a malloc, copy and free: a small but realistic workload. |

See [`cgo_nop.go`](cgo_nop.go) and [`cgo_test.go`](cgo_test.go).

## Why it got faster

The speedup comes from this runtime change, first released in Go 1.26:

- **runtime: eliminate _Psyscall** (Michael Knyszek)
  [CL 646198](https://go-review.googlesource.com/c/go/+/646198) /
  [7244e92](https://github.com/golang/go/commit/7244e9221ff25b0c93a13ad8f1aa8917ca50f697)

Before this change, every syscall or cgo call moved the P into the `_Psyscall`
state and back. The CL removes that state and synchronizes on the goroutine's
`_Gsyscall` status instead. That removes one atomic store and one atomic CAS from
every syscall and cgo call. The CL itself reports `CgoCall` -18% on an AMD EPYC
7B13. On this desktop Ryzen it is about 30%.

## Reproduce

```sh
git clone https://github.com/mattn/go-cgo-overhead-benchmark
cd go-cgo-overhead-benchmark

go install golang.org/dl/go1.25.14@latest && go1.25.14 download
go install golang.org/dl/go1.26.11@latest && go1.26.11 download
go install golang.org/dl/go1.27.4@latest  && go1.27.4 download
go install golang.org/x/perf/cmd/benchstat@latest

./test.sh
# To include a development build:
GOTIP=$HOME/dev/go/bin/go ./test.sh
```

Set `COUNT` to change the number of runs (default 10). A C compiler is required.
Absolute numbers depend on the CPU. Look at the relative change.

---

## 日本語

**要約:Go 1.26 では、cgo 呼び出し1回のコストが Go 1.25 より約 30% 下がりました(32ns → 22ns)。**

Go 1.26 で **cgo 呼び出しのコスト**がどれだけ下がったかを見る、小さなベンチマークです。
Go 1.27 と開発版(tip)でも同じ水準が続いていることを確認しています。

### 結果

1回の処理にかかった時間です(短いほど速い)。括弧内は Go 1.25 との比較です。

| ベンチマーク | Go 1.25.14 | Go 1.26.11 | Go 1.27.4 | tip (go1.28-devel) |
|---|---:|---:|---:|---:|
| `CgoNop`(cgo 呼び出し1回) | 31.93 ns | **22.20 ns** (-30.5%) | **21.66 ns** (-32.2%) | **22.48 ns** (-29.6%) |
| `CgoGetenv`(cgo 呼び出し3回 + malloc/free) | 168.2 ns | **134.7 ns** (-19.9%) | **131.6 ns** (-21.7%) | **135.3 ns** (-19.5%) |
| 幾何平均 | 73.27 ns | 54.68 ns (-25.4%) | 53.38 ns (-27.1%) | 55.17 ns (-24.7%) |

空の C 関数を1回呼ぶコストは **約 32ns から約 22ns へ、約 30% 減りました**。
`CString` → `getenv` → `free` の3回の呼び出しでは約 20% 減っています。
Go 1.27 と tip は Go 1.26 との差が誤差の範囲で、1.26 で入った改善がそのまま続いています。

### 何を計っているか

- `BenchmarkCgoNop`: 空の C 関数を1回呼びます。cgo 呼び出しそのもののコストです。
- `BenchmarkCgoGetenv`: `C.CString("PATH")`、`getenv(3)`、`C.free` を順に呼びます。cgo 呼び出し3回に加えて malloc、コピー、free が入る、実際のコードに近い処理です。

### なぜ速くなったか

Go 1.26 から入った runtime の変更
[CL 646198「runtime: eliminate _Psyscall」](https://go-review.googlesource.com/c/go/+/646198)
によるものです。

これまでは syscall や cgo を呼ぶたびに、P を `_Psyscall` 状態にして戻していました。
この CL はその状態を廃止し、goroutine の `_Gsyscall` 状態で同期するように変えました。
その結果、syscall と cgo の経路から atomic Store と atomic CAS が1回ずつ減っています。

### 再現方法

上の「Reproduce」の手順を参照してください。
絶対値は CPU によって変わるので、比率を見てください。
