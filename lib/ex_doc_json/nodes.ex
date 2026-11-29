defmodule ExDocJSON.ProjectNode do
  @moduledoc """
  Structure that represents a *project*

  This struct represents the top-level information of the generated JSON.

  ## Fields

  * `about` - Indicates the version of the JSON structure format.
  * `name` - Project name
  * `version` - Project version
  * `description` - Project summary description
  * `homepage_url` - Specifies the project's home page
  * `source_url` - Specifies the project's source code location
  * `language` - Identifies the primary language of the documents.
  * `icon` - Path to the project's logo
  * `items` - This JSON object contains modules, exceptions, protocols,
    behaviours, Mix tasks, and extras details.
  """

  @derive [Jason.Encoder]
  defstruct [
    :description,
    :homepage_url,
    :icon,
    :items,
    :language,
    :name,
    :source_url,
    :version,
    about: "ExDoc/version/1"
  ]

  @type t :: %__MODULE__{
          about: String.t(),
          description: String.t() | nil,
          homepage_url: String.t() | nil,
          icon: String.t() | nil,
          items: map,
          language: String.t(),
          name: String.t(),
          source_url: String.t() | nil,
          version: String.t()
        }
end
