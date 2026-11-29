defmodule ExDoc.Formatter.JSONTest do
  use ExUnit.Case, async: true

  alias ExDoc.Formatter.JSON

  @moduletag :tmp_dir

  @source_url "https://github.com/elixir-lang/elixir"

  # The fixtures are compiled, with docs, by test/test_helper.exs
  setup_all do
    %{beam_dir: Application.fetch_env!(:ex_doc_json, :fixtures_beam_dir)}
  end

  defp generate(%{beam_dir: beam_dir, tmp_dir: tmp_dir}, options \\ []) do
    options =
      Keyword.merge(
        [
          formatters: ["json"],
          output: tmp_dir,
          extras: ["test/fixtures/README.md"],
          source_url: @source_url,
          source_ref: "main"
        ],
        options
      )

    {project, options} = Keyword.pop(options, :project, "Elixir")

    ExDoc.generate(project, "1.0.1", [beam_dir], options)
  end

  defp decode(tmp_dir, filename \\ "elixir.json") do
    tmp_dir |> Path.join(filename) |> File.read!() |> Jason.decode!()
  end

  defp find(nodes, key, value), do: Enum.find(nodes, &(&1[key] == value))

  describe "ExDoc integration" do
    test "is found by its short name and reports the generated file", context do
      assert [%{entrypoint: entrypoint, formatter: JSON, warned?: false}] = generate(context)

      assert Path.expand(entrypoint) == Path.join(context.tmp_dir, "elixir.json")
    end

    test "lets ExDoc remove the file of a previous build", context do
      generate(context)
      assert File.exists?(Path.join(context.tmp_dir, "elixir.json"))

      generate(context, project: "Renamed")
      assert File.exists?(Path.join(context.tmp_dir, "renamed.json"))
      refute File.exists?(Path.join(context.tmp_dir, "elixir.json"))
    end

    test "implements the formatter behaviour without autolinking" do
      Code.ensure_loaded!(JSON)

      assert ExDoc.Formatter in (JSON.module_info(:attributes)[:behaviour] || [])
      assert function_exported?(JSON, :run, 3)
      refute function_exported?(JSON, :autolink_options, 0)
    end

    test "names the file after the downcased project", context do
      formatter_config =
        ExDoc.Formatter.Config.build("MyProject", "0.1.0", output: context.tmp_dir)

      assert %{entrypoint: entrypoint, build: ["myproject.json"]} =
               JSON.run(formatter_config, [], [])

      assert Path.basename(entrypoint) == "myproject.json"

      assert %{
               "name" => "MyProject",
               "items" => %{
                 "modules" => [],
                 "exceptions" => [],
                 "protocols" => [],
                 "tasks" => [],
                 "behaviours" => [],
                 "extras" => []
               }
             } = decode(context.tmp_dir, "myproject.json")
    end
  end

  describe "project" do
    test "includes the top-level information", context do
      generate(context,
        language: "fr",
        description: "A dynamic, functional language",
        homepage_url: "https://elixir-lang.org",
        logo: "assets/logo.png"
      )

      assert %{
               "about" => "ExDoc/version/1",
               "name" => "Elixir",
               "version" => "1.0.1",
               "description" => "A dynamic, functional language",
               "homepage_url" => "https://elixir-lang.org",
               "source_url" => @source_url,
               "language" => "fr",
               "icon" => "assets/logo.png",
               "items" => items
             } = decode(context.tmp_dir)

      assert items |> Map.keys() |> Enum.sort() ==
               ~w(behaviours exceptions extras modules protocols tasks)
    end

    test "defaults optional information to null", context do
      generate(context, source_url: nil)

      assert %{
               "description" => nil,
               "homepage_url" => nil,
               "source_url" => nil,
               "icon" => nil,
               "language" => "en"
             } = decode(context.tmp_dir)
    end
  end

  describe "modules" do
    setup context do
      generate(context)
      %{items: decode(context.tmp_dir)["items"]}
    end

    test "are split by kind", %{items: items} do
      titles = fn section -> Enum.map(items[section], & &1["title"]) end

      assert titles.("modules") == ["CompiledWithDocs", "CompiledWithDocs.Nested"]
      assert titles.("exceptions") == ["RandomError"]
      assert titles.("protocols") == ["CustomProtocol"]
      assert titles.("behaviours") == ["CustomBehaviour"]
      assert titles.("tasks") == ["mix custom"]
    end

    test "include the module details", %{items: items} do
      assert %{
               "id" => "CompiledWithDocs",
               "module" => "Elixir.CompiledWithDocs",
               "title" => "CompiledWithDocs",
               "nested_title" => nil,
               "nested_context" => nil,
               "group" => nil,
               "type" => "module",
               "language" => "Elixir.ExDoc.Language.Elixir",
               "deprecated" => nil,
               "annotations" => ["example_module_tag"],
               "doc_format" => "text/markdown",
               "source_doc" => %{"en" => "moduledoc\n\n## Example ☃ Unicode > escaping" <> _},
               "doc_line" => 2,
               "source_path" => "test/fixtures/compiled_with_docs.ex",
               "source_url" => @source_url <> "/blob/main/test/fixtures/compiled_with_docs.ex#L1",
               "docs_groups" => ["Functions"],
               "typespecs" => []
             } = find(items["modules"], "title", "CompiledWithDocs")

      assert %{
               "type" => "task",
               "module" => "Elixir.Mix.Tasks.Custom",
               "id" => "Mix.Tasks.Custom"
             } =
               find(items["tasks"], "title", "mix custom")
    end

    test "export missing documentation as none", %{items: items} do
      assert %{"source_doc" => "none", "docs" => [], "docs_groups" => []} =
               find(items["modules"], "title", "CompiledWithDocs.Nested")
    end

    test "include functions, macros, and guards", %{items: items} do
      %{"docs" => docs} = find(items["modules"], "title", "CompiledWithDocs")

      assert Enum.map(docs, & &1["id"]) == [
               "__struct__/0",
               "example/2",
               "example_1/0",
               "example_with_h3/0",
               "example_without_docs/0",
               "flatten/1",
               "is_zero/1",
               "name/with/slashes/0"
             ]

      assert find(docs, "id", "example/2") == %{
               "id" => "example/2",
               "name" => "example",
               "arity" => 2,
               "type" => "function",
               "signature" => "example(foo, bar \\\\ Baz)",
               "defaults" => [%{"name" => "example", "arity" => 1}],
               "group" => "Functions",
               "deprecated" => "Use something else instead",
               "annotations" => [],
               "source_doc" => %{"en" => "Some example"},
               "doc_line" => 18,
               "source_path" => "test/fixtures/compiled_with_docs.ex",
               "source_url" => @source_url <> "/blob/main/test/fixtures/compiled_with_docs.ex#L21"
             }

      assert %{"type" => "macro", "annotations" => ["since 1.3.0", "macro"]} =
               find(docs, "id", "example_1/0")

      assert %{"signature" => "%CompiledWithDocs{}", "annotations" => ["struct"]} =
               find(docs, "id", "__struct__/0")

      assert %{"source_doc" => "none"} = find(docs, "id", "example_without_docs/0")
    end

    test "separate types from callbacks and functions", %{items: items} do
      assert %{"docs_groups" => ["Types", "Callbacks", "Functions"]} =
               behaviour = find(items["behaviours"], "title", "CustomBehaviour")

      assert [%{"id" => "t:greeting/0", "name" => "greeting", "type" => "type"} = type] =
               behaviour["typespecs"]

      assert %{"group" => "Types", "source_doc" => %{"en" => "A greeting"}} = type

      assert [
               %{"id" => "c:hello/1", "type" => "callback", "group" => "Callbacks"},
               %{"id" => "c:optional/0", "type" => "callback", "annotations" => ["optional"]},
               %{"id" => "greet/1", "type" => "function", "group" => "Functions"}
             ] = behaviour["docs"]

      assert [%{"id" => "t:t/0"}] =
               find(items["protocols"], "title", "CustomProtocol")["typespecs"]
    end
  end

  describe "groups" do
    test "order functions by group", context do
      generate(context, groups_for_docs: [Examples: &(&1[:purpose] == :example)])

      module = find(decode(context.tmp_dir)["items"]["modules"], "title", "CompiledWithDocs")

      assert module["docs_groups"] == ["Examples", "Functions"]

      assert Enum.map(module["docs"], &{&1["group"], &1["id"]}) == [
               {"Examples", "example/2"},
               {"Examples", "example_with_h3/0"},
               {"Functions", "__struct__/0"},
               {"Functions", "example_1/0"},
               {"Functions", "example_without_docs/0"},
               {"Functions", "flatten/1"},
               {"Functions", "is_zero/1"},
               {"Functions", "name/with/slashes/0"}
             ]
    end
  end

  describe "extras" do
    test "include pages in their source format", context do
      generate(context, groups_for_extras: [Guides: ~r/README/])

      assert [
               %{
                 "id" => "readme",
                 "title" => "README",
                 "group" => "Guides",
                 "type" => "extra",
                 "source" => "`RandomError`\n" <> _,
                 "source_path" => "test/fixtures/README.md",
                 "source_url" => @source_url <> "/blob/main/test/fixtures/README.md#L1"
               }
             ] = decode(context.tmp_dir)["items"]["extras"]
    end

    test "include cheatsheets, notebooks, and plain text", context do
      generate(context,
        extras: [
          "test/fixtures/cheatsheet.cheatmd",
          "test/fixtures/notebook.livemd",
          "test/fixtures/notice.txt"
        ]
      )

      assert [
               %{
                 "id" => "cheatsheet",
                 "title" => "Cheatsheet",
                 "type" => "cheatmd",
                 "source" => "# Cheatsheet\n\n## Basics\n\n#### Lists\n" <> _,
                 "source_path" => "test/fixtures/cheatsheet.cheatmd"
               },
               %{
                 "id" => "notebook",
                 "title" => "Notebook",
                 "type" => "livemd",
                 "source" => "# Notebook\n\n## Section\n" <> _,
                 "source_path" => "test/fixtures/notebook.livemd"
               },
               %{
                 "id" => "notice",
                 "title" => "notice",
                 "type" => "extra",
                 "source" => "Plain *text*, exported as is.\n",
                 "source_path" => "test/fixtures/notice.txt"
               }
             ] = decode(context.tmp_dir)["items"]["extras"]
    end

    test "include external links", context do
      generate(context, extras: ["Elixir Website": [url: "https://elixir-lang.org"]])

      assert decode(context.tmp_dir)["items"]["extras"] == [
               %{
                 "id" => "elixir-website",
                 "title" => "Elixir Website",
                 "group" => nil,
                 "type" => "url",
                 "url" => "https://elixir-lang.org"
               }
             ]
    end
  end

  describe "run/3" do
    test "exports documentation that is not a string as HTML", context do
      formatter_config = ExDoc.Formatter.Config.build("Erlang", "1.0.0", output: context.tmp_dir)

      doc = [{:p, [], ["Returns ", {:code, [], ["ok"], %{}}, "."], %{}}]
      erlang_doc = %{"en" => [{:p, [], ["Returns ", {:code, [], ["ok"]}, "."]}]}

      module = %ExDoc.ModuleNode{
        id: "sample",
        module: :sample,
        title: "sample",
        type: :module,
        language: ExDoc.Language.Erlang,
        source_format: "application/erlang+html",
        source_doc: erlang_doc,
        doc: doc,
        docs_groups: [
          %ExDoc.DocGroupNode{
            title: "Functions",
            docs: [
              %ExDoc.DocNode{
                id: "start/0",
                name: :start,
                type: :function,
                signature: "start()",
                group: "Functions",
                source_doc: erlang_doc,
                doc: doc
              }
            ]
          }
        ]
      }

      JSON.run(formatter_config, [module], [])

      assert [
               %{
                 "doc_format" => "application/erlang+html",
                 "language" => "Elixir.ExDoc.Language.Erlang",
                 "source_doc" => %{"en" => "<p>Returns <code>ok</code>.</p>"},
                 "docs" => [
                   %{
                     "id" => "start/0",
                     "source_doc" => %{"en" => "<p>Returns <code>ok</code>.</p>"}
                   }
                 ]
               }
             ] = decode(context.tmp_dir, "erlang.json")["items"]["modules"]
    end

    test "exports each language of documentation that is not a string", context do
      formatter_config = ExDoc.Formatter.Config.build("Erlang", "1.0.0", output: context.tmp_dir)

      module = %ExDoc.ModuleNode{
        id: "sample",
        module: :sample,
        title: "sample",
        type: :module,
        language: ExDoc.Language.Erlang,
        source_format: "application/erlang+html",
        source_doc: %{"en" => [{:p, [], ["Hello"]}], "es" => [{:p, [], ["Hola"]}]},
        # ExDoc only parses the English documentation
        doc: [{:p, [], ["Hello"], %{}}],
        docs_groups: [
          %ExDoc.DocGroupNode{
            title: "Functions",
            docs: [
              %ExDoc.DocNode{
                id: "start/0",
                name: :start,
                type: :function,
                signature: "start()",
                group: "Functions",
                source_doc: %{"es" => [{:p, [], ["Inicia"]}]},
                doc: nil
              }
            ]
          }
        ]
      }

      JSON.run(formatter_config, [module], [])

      assert [
               %{
                 "source_doc" => %{"en" => "<p>Hello</p>", "es" => "<p>Hola</p>"},
                 "docs" => [%{"id" => "start/0", "source_doc" => %{"es" => "<p>Inicia</p>"}}]
               }
             ] = decode(context.tmp_dir, "erlang.json")["items"]["modules"]
    end

    test "exports hidden documentation as is", context do
      formatter_config = ExDoc.Formatter.Config.build("Elixir", "1.0.1", output: context.tmp_dir)

      module = %ExDoc.ModuleNode{
        id: "Hidden",
        module: Hidden,
        title: "Hidden",
        type: :module,
        language: ExDoc.Language.Elixir,
        source_format: "text/markdown",
        source_doc: :hidden
      }

      JSON.run(formatter_config, [module], [])

      assert [%{"title" => "Hidden", "source_doc" => "hidden"}] =
               decode(context.tmp_dir)["items"]["modules"]
    end

    test "keeps modules of unknown kinds", context do
      formatter_config = ExDoc.Formatter.Config.build("Elixir", "1.0.1", output: context.tmp_dir)

      module = %ExDoc.ModuleNode{
        id: "Unknown",
        module: Unknown,
        title: "Unknown",
        type: :component,
        language: ExDoc.Language.Elixir,
        source_doc: :none
      }

      JSON.run(formatter_config, [module], [])

      assert [%{"title" => "Unknown", "type" => "component"}] =
               decode(context.tmp_dir)["items"]["modules"]
    end
  end
end
