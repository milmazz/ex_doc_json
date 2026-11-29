# ExDoc reads the documentation and debug info chunks of the fixtures, and
# `mix test` compiles the test files without them. The fixtures are compiled
# here, before that happens, and both options are set so that this does not
# depend on when Mix turns them off.
beam_dir = Path.join(Mix.Project.build_path(), "fixtures")
File.rm_rf!(beam_dir)
File.mkdir_p!(beam_dir)

compiler_options = [docs: true, debug_info: true]
previous = for {key, _} <- compiler_options, do: {key, Code.get_compiler_option(key)}
Enum.each(compiler_options, fn {key, value} -> Code.put_compiler_option(key, value) end)

{:ok, _modules, _warnings} =
  "test/fixtures/*.ex"
  |> Path.wildcard()
  |> Kernel.ParallelCompiler.compile_to_path(beam_dir, return_diagnostics: true)

Enum.each(previous, fn {key, value} -> Code.put_compiler_option(key, value) end)
true = Code.prepend_path(beam_dir)
Application.put_env(:ex_doc_json, :fixtures_beam_dir, beam_dir)

ExUnit.start()
