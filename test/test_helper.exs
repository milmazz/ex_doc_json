# `mix test` compiles without the documentation chunk, which is precisely what
# the fixtures are for, so they are compiled here with docs enabled.
beam_dir = Path.join(Mix.Project.build_path(), "fixtures")
File.rm_rf!(beam_dir)
File.mkdir_p!(beam_dir)

docs? = Code.get_compiler_option(:docs)
Code.put_compiler_option(:docs, true)

{:ok, _modules, _warnings} =
  "test/fixtures/*.ex"
  |> Path.wildcard()
  |> Kernel.ParallelCompiler.compile_to_path(beam_dir, return_diagnostics: true)

Code.put_compiler_option(:docs, docs?)
true = Code.prepend_path(beam_dir)
Application.put_env(:ex_doc_json, :fixtures_beam_dir, beam_dir)

ExUnit.start()
