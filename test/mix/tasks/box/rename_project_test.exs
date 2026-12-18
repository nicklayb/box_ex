defmodule Mix.Tasks.Box.RenameProjectTest do
  use Box.BaseCase

  alias Mix.Tasks.Box.RenameProject

  @moduletag :tmp_dir

  @from_name "springfield_nuclear"
  @to_name "kwik_e_mart"

  @main_file_path "lib/springfield_nuclear.ex"
  @renamed_main_file_path "lib/kwik_e_mart.ex"
  @nested_folder_path "lib/springfield_nuclear"
  @renamed_nested_folder_path "lib/kwik_e_mart"
  @nested_file_name "reactor.ex"

  @main_file_content """
  defmodule SpringfieldNuclear do
    @moduledoc "Owned by Charles Montgomery Burns"

    def endpoint, do: SpringfieldNuclearWeb.Endpoint
    def application, do: :springfield_nuclear
    def web_application, do: :springfield_nuclear_web
    def database_url, do: System.get_env("SPRINGFIELD_NUCLEAR_DATABASE_URL")
  end
  """

  @nested_file_content """
  defmodule SpringfieldNuclear.Reactor do
    @moduledoc "Sector 7G, supervised by Homer Simpson"

    def otp_app, do: :springfield_nuclear
  end
  """

  @expected_main_file_fragments [
    "defmodule KwikEMart do",
    "KwikEMartWeb.Endpoint",
    ":kwik_e_mart",
    ":kwik_e_mart_web",
    "KWIK_E_MART_DATABASE_URL"
  ]

  @old_name_casings ["springfield_nuclear", "SpringfieldNuclear", "SPRINGFIELD_NUCLEAR"]

  describe "run/1" do
    setup [:create_main_file, :create_nested_folder]

    test "renames files, folders and content in every casing", %{tmp_dir: tmp_dir} do
      RenameProject.run(["--from", @from_name, "--to", @to_name, "--folder", tmp_dir])

      refute File.exists?(Path.join(tmp_dir, @main_file_path))
      refute File.exists?(Path.join(tmp_dir, @nested_folder_path))
      assert File.dir?(Path.join(tmp_dir, @renamed_nested_folder_path))

      main_file_content = File.read!(Path.join(tmp_dir, @renamed_main_file_path))

      for expected_fragment <- @expected_main_file_fragments do
        assert main_file_content =~ expected_fragment
      end

      nested_file_content =
        tmp_dir
        |> Path.join(@renamed_nested_folder_path)
        |> Path.join(@nested_file_name)
        |> File.read!()

      assert nested_file_content =~ "defmodule KwikEMart.Reactor do"
      assert nested_file_content =~ ":kwik_e_mart"

      for content <- [main_file_content, nested_file_content],
          old_name <- @old_name_casings do
        refute content =~ old_name
      end
    end

    test "raises when names are not snake cased", %{tmp_dir: tmp_dir} do
      assert_raise RuntimeError, ~r/Expected snake case only/, fn ->
        RenameProject.run(["--from", "SpringfieldNuclear", "--to", @to_name, "--folder", tmp_dir])
      end

      assert File.read!(Path.join(tmp_dir, @main_file_path)) == @main_file_content
    end
  end

  describe "run/1 with --dry-run" do
    setup [:create_main_file, :create_nested_folder]

    test "leaves everything untouched on dry run", %{tmp_dir: tmp_dir} do
      RenameProject.run([
        "--from",
        @from_name,
        "--to",
        @to_name,
        "--folder",
        tmp_dir,
        "--dry-run"
      ])

      refute File.exists?(Path.join(tmp_dir, @renamed_main_file_path))
      refute File.exists?(Path.join(tmp_dir, @renamed_nested_folder_path))
      assert File.read!(Path.join(tmp_dir, @main_file_path)) == @main_file_content

      assert tmp_dir
             |> Path.join(@nested_folder_path)
             |> Path.join(@nested_file_name)
             |> File.read!() == @nested_file_content
    end
  end

  defp create_main_file(%{tmp_dir: tmp_dir}) do
    tmp_dir
    |> Path.join(@main_file_path)
    |> write_file!(@main_file_content)
  end

  defp create_nested_folder(%{tmp_dir: tmp_dir}) do
    tmp_dir
    |> Path.join(@nested_folder_path)
    |> Path.join(@nested_file_name)
    |> write_file!(@nested_file_content)
  end

  defp write_file!(path, content) do
    path
    |> Path.dirname()
    |> File.mkdir_p!()

    File.write!(path, content)
  end
end
