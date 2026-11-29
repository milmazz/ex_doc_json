defmodule ExDocJson.MixProject do
  use Mix.Project

  @version "0.3.0"
  @source_url "https://github.com/milmazz/ex_doc_json"

  def project do
    [
      app: :ex_doc_json,
      version: @version,
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Creates documentation for Elixir projects in JSON format",
      package: package(),
      name: "ExDocJSON",
      source_url: @source_url,
      docs: docs(),
      # Fixtures are compiled by test/test_helper.exs
      test_ignore_filters: [&String.starts_with?(&1, "test/fixtures/")]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      # v0.40.0 has no `description` in the formatter configuration. CI sets
      # EX_DOC_VERSION to test against the oldest supported version.
      {:ex_doc, System.get_env("EX_DOC_VERSION", "~> 0.40 and >= 0.40.1")},
      {:jason, "~> 1.4"}
    ]
  end

  defp package do
    [
      maintainers: ["Milton Mazzarri"],
      licenses: ["Apache-2.0"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "https://hexdocs.pm/ex_doc_json/changelog.html"
      }
    ]
  end

  defp docs do
    [
      extras: ["README.md", "CHANGELOG.md"],
      source_ref: "v#{@version}",
      main: "readme"
    ]
  end
end
