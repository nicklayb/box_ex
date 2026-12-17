if Code.ensure_loaded?(Ecto.Repo) do
  defmodule Box.Ecto.Pagination.Page do
    alias Box.Ecto.Pagination.Page

    defstruct [:results, :query, :has_next_page, :limit, :offset, :sort_by, :index]

    @type result :: any()
    @type query :: Ecto.Queryable.t()

    @type sort_by :: function() | {:asc | :desc, atom()} | atom()

    @type t :: %Page{
            results: [result()],
            query: query(),
            has_next_page: boolean(),
            limit: non_neg_integer(),
            offset: non_neg_integer(),
            sort_by: sort_by()
          }

    @doc """
    Creates a new page from another page and some results

    ## Examples

        iex> page = Box.Ecto.Pagination.Page.new(["Homer", "Marge"], :citizens, 2, 0, :id)
        iex> next_page = Box.Ecto.Pagination.Page.new(["Bart"], page)
        iex> {next_page.results, next_page.limit, next_page.has_next_page}
        {["Bart"], 2, false}
    """
    @spec new([result()], t()) :: t()
    def new(results, %Page{query: query, sort_by: sort_by, limit: limit, offset: offset}) do
      new(results, query, limit, offset, sort_by)
    end

    @doc """
    Creates a new page. Results are expected to be fetched with `limit + 1`
    so that the extra result indicates a next page.

    ## Examples

        iex> page = Box.Ecto.Pagination.Page.new(["Homer", "Marge", "Bart"], :citizens, 2, 0, :id)
        iex> {page.results, page.has_next_page}
        {["Homer", "Marge"], true}
    """
    @spec new([result()], query(), non_neg_integer(), non_neg_integer(), sort_by()) :: t()
    def new(results, query, limit, offset, sort_by) do
      has_next_page = Enum.count(results) > limit

      %Page{
        results: Enum.take(results, limit),
        query: query,
        has_next_page: has_next_page,
        limit: limit,
        offset: offset,
        sort_by: sort_by
      }
    end

    @doc """
    Merges two pages together using a merge function.

    ## Examples

        iex> left_page = Box.Ecto.Pagination.Page.new(["Homer"], :citizens, 1, 0, :id)
        iex> right_page = Box.Ecto.Pagination.Page.new(["Marge"], :citizens, 1, 1, :id)
        iex> merged_page = Box.Ecto.Pagination.Page.merge(left_page, right_page)
        iex> {merged_page.results, merged_page.offset}
        {["Homer", "Marge"], 1}
    """
    @spec merge(t(), t(), ([result()], [result()] -> any())) :: t()
    def merge(
          %Page{results: previous_results},
          %Page{} = right,
          merge_function \\ &Kernel.++/2
        ) do
      map_results(right, fn new_results -> merge_function.(previous_results, new_results) end)
    end

    @doc """
    Maps results over

    ## Examples

        iex> page = Box.Ecto.Pagination.Page.new(["Homer", "Marge"], :citizens, 2, 0, :id)
        iex> Box.Ecto.Pagination.Page.map_results(page, &Enum.reverse/1).results
        ["Marge", "Homer"]
    """
    @spec map_results(t(), ([any()] -> [any()])) :: t()
    def map_results(%Page{results: results} = page, function) do
      %Page{page | results: function.(results)}
    end

    @doc """
    Maps invdividual result over

    ## Examples

        iex> page = Box.Ecto.Pagination.Page.new(["Homer", "Marge"], :citizens, 2, 0, :id)
        iex> Box.Ecto.Pagination.Page.map_every_results(page, &String.upcase/1).results
        ["HOMER", "MARGE"]
    """
    @spec map_every_results(t(), (any() -> any())) :: t()
    def map_every_results(%Page{} = page, function) do
      map_results(page, &Enum.map(&1, function))
    end
  end
end
