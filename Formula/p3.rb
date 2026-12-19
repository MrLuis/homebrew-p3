class P3 < Formula
  desc "Pascal compiler built on LLVM"
  homepage "https://github.com/MrLuis/p3"
  url "https://github.com/MrLuis/p3/archive/refs/tags/v0.1.4-rc.2.tar.gz"
  sha256 "8d6dea17e2e380ce29557628de0ab84429fe246e41ec194574782cbf7c894815"
  license "Apache-2.0" => { with: "LLVM-exception" }
  head "https://github.com/MrLuis/p3.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+(?:-rc\.\d+)?)$/i)
  end

  bottle do
    root_url "https://github.com/MrLuis/homebrew-p3/releases/download/p3-0.1.4-rc.1"
    sha256               arm64_tahoe:   "64fc4227f76ecef9c705af0e30a4bf05c054ad08073978353c62d6ae7011c473"
    sha256               arm64_sequoia: "7a0e45975f34a9fcfef84a4ddc925ee75a586f43c73477125dec8ce93583c9f1"
    sha256 cellar: :any, x86_64_linux:  "8ee8af95d75d72d6b82a5b64bf15f51e232de157d5a20ea3d6f04c130aedd5a5"
  end

  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on "python@3.14" => :build
  depends_on "llvm"

  def install
    llvm = Formula["llvm"]
    args = %W[
      -DLLVM_DIR=#{llvm.opt_lib}/cmake/llvm
      -DPython3_EXECUTABLE=#{which("python3.14")}
      -DP3_CROSS_TARGETS=OFF
    ]
    system "cmake", "-S", ".", "-B", "build", "-G", "Ninja", *args, *std_cmake_args
    # The compiler, the language server, the runtime (and the runtime's IR, for inlining) and the
    # unit library: not the tests or the self-hosted compiler.
    system "cmake", "--build", "build", "--target", "p3", "p3-lsp", "pascalrt", "pascalrt-ir", "rtl"
    system "cmake", "--install", "build"
  end

  test do
    assert_path_exists lib/"pascal/libpascalrt.ll"
    assert_path_exists bin/"p3-lsp"

    (testpath/"hello.pas").write <<~PASCAL
      program hello;
      begin
        writeln('Hello, World!');
      end.
    PASCAL
    system bin/"p3", "hello.pas", "-o", "hello"
    assert_equal "Hello, World!", shell_output("./hello").chomp

    # A library unit, at -O2 (inlined runtime) and from its installed object.
    (testpath/"units.pas").write <<~PASCAL
      program units;
      uses sysutils;
      begin
        writeln(UpperCase('installed'), ' ', IntToStr(6 * 7));
      end.
    PASCAL
    system bin/"p3", "--mode=objfpc", "-O2", "units.pas", "-o", "units"
    assert_equal "INSTALLED 42", shell_output("./units").chomp
    system bin/"p3", "--mode=objfpc", "-O2", "-fseparate-units", "units.pas", "-o", "separate"
    assert_equal "INSTALLED 42", shell_output("./separate").chomp
  end
end
