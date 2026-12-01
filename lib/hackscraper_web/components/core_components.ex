defmodule HackScraperWeb.CoreComponents do
  @moduledoc """
  Provides core UI components.

  At first glance, this module may seem daunting, but its goal is to provide
  core building blocks for your application, such as modals, tables, and
  forms. The components consist mostly of markup and are well-documented
  with doc strings and declarative assigns. You may customize and style
  them in any way you want, based on your application growth and needs.

  The default components use Tailwind CSS, a utility-first CSS framework.
  See the [Tailwind CSS documentation](https://tailwindcss.com) to learn
  how to customize them or feel free to swap in another framework altogether.

  Icons are provided by [heroicons](https://heroicons.com). See `icon/1` for usage.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS

  attr :url, :string, required: true
  attr :text, :string
  attr :class, :string, default: nil
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the link"

  def external(assigns) do
    ~H"""
    <.link
      target="_blank"
      rel="noopener"
      href={@url}
      class={[@class, "link"]}
      {@rest}
      phx-no-format
    >{assigns[:text] || @url}</.link>
    """
  end

  @doc """
  Renders secondary URLs less prominently than the primary one.
  """
  attr :urls, :list, default: []
  attr :class, :string, default: nil
  attr :rest, :global

  def other_urls(assigns) do
    assigns = assign(assigns, :urls, assigns.urls || [])

    ~H"""
    <ul :if={@urls != []} class={["mt-1 space-y-0.5 text-xs text-gray-500", @class]}>
      <li :for={url <- @urls} class="truncate">
        <.external url={url} class="!text-gray-500" {@rest} />
      </li>
    </ul>
    """
  end

  attr :date, DateTime
  attr :format, :string, values: ~w(long short), default: "long"
  attr :id, :string
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the span"

  def date(assigns) do
    assigns = assign_new(assigns, :id, fn -> "date-#{System.unique_integer()}" end)

    if !assigns.date do
      ~H"""
      <span id={@id} {@rest}>N/A</span>
      """
    else
      ~H"""
      <span id={@id} phx-hook="formatDate" data-format={@format} {@rest}>
        {Calendar.strftime(@date, "%Y-%m-%d %H:%M UTC")}
      </span>
      """
    end
  end

  @doc """
  Renders a modal.

  ## Examples

      <.modal id="confirm-modal">
        This is a modal.
      </.modal>

  JS commands may be passed to the `:on_cancel` to configure
  the closing/cancel event, for example:

      <.modal id="confirm" on_cancel={JS.navigate(~p"/posts")}>
        This is another modal.
      </.modal>

  """
  attr :id, :string, required: true
  attr :show, :boolean, default: false
  attr :on_cancel, JS, default: %JS{}
  slot :inner_block, required: true

  def modal(assigns) do
    ~H"""
    <div
      id={@id}
      phx-mounted={@show && show_modal(@id)}
      phx-remove={hide_modal(@id)}
      data-cancel={JS.exec(@on_cancel, "phx-remove")}
      class="relative z-50 hidden"
    >
      <div id={"#{@id}-bg"} class="bg-zinc-50/90 fixed inset-0 transition-opacity" aria-hidden="true" />
      <div
        class="fixed inset-0 overflow-y-auto"
        aria-labelledby={"#{@id}-title"}
        aria-describedby={"#{@id}-description"}
        role="dialog"
        aria-modal="true"
        tabindex="0"
      >
        <div class="flex min-h-full items-center justify-center">
          <div class="w-full max-w-3xl sm:p-6 lg:py-8">
            <.focus_wrap
              id={"#{@id}-container"}
              phx-window-keydown={JS.exec("data-cancel", to: "##{@id}")}
              phx-key="escape"
              phx-click-away={JS.exec("data-cancel", to: "##{@id}")}
              class="shadow-zinc-700/10 ring-zinc-700/10 relative hidden rounded-2xl bg-white p-6 shadow-lg ring-1 transition"
            >
              <div class="absolute top-6 right-5">
                <button
                  phx-click={JS.exec("data-cancel", to: "##{@id}")}
                  type="button"
                  class="-m-3 flex-none p-3 opacity-90 hover:opacity-50"
                  aria-label="close"
                >
                  <.icon name="hero-x-mark" class="h-5 w-5" />
                </button>
              </div>
              <div id={"#{@id}-content"}>
                {render_slot(@inner_block)}
              </div>
            </.focus_wrap>
          </div>
        </div>
      </div>
    </div>
    """
  end

  @doc """
  Renders flash notices.

  ## Examples

      <.flash kind={:info} flash={@flash} />
      <.flash kind={:info} phx-mounted={show("#flash")}>Welcome Back!</.flash>
  """
  attr :id, :string, doc: "the optional id of flash container"
  attr :flash, :map, default: %{}, doc: "the map of flash messages to display"
  attr :title, :string, default: nil
  attr :kind, :atom, values: [:info, :error], doc: "used for styling and flash lookup"
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the flash container"

  slot :inner_block, doc: "the optional inner block that renders the flash message"

  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <div
      :if={msg = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      phx-click={JS.push("lv:clear-flash", value: %{key: @kind}) |> hide("##{@id}")}
      role="alert"
      class={[
        "fixed top-2 right-2 mr-2 w-80 sm:w-96 z-50 rounded-lg p-3 ring-1",
        @kind == :info && "bg-emerald-50 text-emerald-800 ring-emerald-500 fill-cyan-900",
        @kind == :error && "bg-rose-50 text-rose-900 shadow-md ring-rose-500 fill-rose-900"
      ]}
      {@rest}
    >
      <p :if={@title} class="flex items-center gap-1.5 text-sm font-semibold leading-6">
        <.icon :if={@kind == :info} name="hero-information-circle-mini" class="h-4 w-4" />
        <.icon :if={@kind == :error} name="hero-exclamation-circle-mini" class="h-4 w-4" />
        {@title}
      </p>
      <p class="mt-2 text-sm leading-5">{msg}</p>
      <button type="button" class="group absolute top-1 right-1 p-2" aria-label="close">
        <.icon name="hero-x-mark-solid" class="h-5 w-5 opacity-40 group-hover:opacity-70" />
      </button>
    </div>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id}>
      <.flash kind={:info} title="Success!" flash={@flash} />
      <.flash kind={:error} title="Error!" flash={@flash} />
      <.flash
        id="client-error"
        kind={:error}
        title="We can't find the internet"
        phx-disconnected={show(".phx-client-error #client-error")}
        phx-connected={hide("#client-error")}
        hidden
      >
        Attempting to reconnect <.icon name="hero-arrow-path" class="ml-1 h-3 w-3 animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title="Something went wrong!"
        phx-disconnected={show(".phx-server-error #server-error")}
        phx-connected={hide("#server-error")}
        hidden
      >
        Hang in there while we get back on track
        <.icon name="hero-arrow-path" class="ml-1 h-3 w-3 animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Renders a simple form.

  ## Examples

      <.simple_form for={@form} phx-change="validate" phx-submit="save">
        <.input field={@form[:email]} label="Email"/>
        <.input field={@form[:username]} label="Username" />
        <:actions>
          <.button>Save</.button>
        </:actions>
      </.simple_form>
  """
  attr :for, :any, required: true, doc: "the data structure for the form"
  attr :as, :any, default: nil, doc: "the server side parameter to collect all input under"

  attr :rest, :global,
    include: ~w(autocomplete name rel action enctype method novalidate target multipart),
    doc: "the arbitrary HTML attributes to apply to the form tag"

  slot :inner_block, required: true
  slot :actions, doc: "the slot for form actions, such as a submit button"

  def simple_form(assigns) do
    ~H"""
    <.form :let={f} for={@for} as={@as} {@rest}>
      <div class="mt-2 space-y-4 bg-white">
        {render_slot(@inner_block, f)}
        <div :for={action <- @actions} class="mt-2 flex items-center justify-between gap-6">
          {render_slot(action, f)}
        </div>
      </div>
    </.form>
    """
  end

  @doc """
  Renders a button.

  ## Examples

      <.button>Send!</.button>
      <.button phx-click="go" class="ml-2">Send!</.button>
  """
  attr :type, :string, default: nil
  attr :class, :string, default: nil
  attr :rest, :global, include: ~w(disabled form name value)

  slot :inner_block, required: true

  def button(assigns) do
    ~H"""
    <button
      type={@type}
      class={[
        "phx-submit-loading:opacity-75 rounded-lg py-2 px-3",
        "text-sm font-semibold leading-6",
        "bg-zinc-900 hover:bg-zinc-700 text-white active:text-white/80",
        "disabled:bg-zinc-300 disabled:hover:bg-zinc-300 disabled:text-zinc-600 disabled:cursor-not-allowed",
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  @doc """
  Renders an input with label and error messages.

  A `Phoenix.HTML.FormField` may be passed as argument,
  which is used to retrieve the input name, id, and values.
  Otherwise all attributes may be passed explicitly.

  ## Types

  This function accepts all HTML input types, considering that:

    * You may also set `type="select"` to render a `<select>` tag

    * `type="checkbox"` is used exclusively to render boolean values

    * For live file uploads, see `Phoenix.Component.live_file_input/1`

  See https://developer.mozilla.org/en-US/docs/Web/HTML/Element/input
  for more information. Unsupported types, such as hidden and radio,
  are best written directly in your templates.

  ## Examples

      <.input field={@form[:email]} type="email" />
      <.input name="my-input" errors={["oh no!"]} />
  """
  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string, default: nil
  attr :value, :any

  attr :type, :string,
    default: "text",
    values: ~w(checkbox color date datetime-local email file month number password
               range search select tel text textarea time url week)

  attr :field, Phoenix.HTML.FormField,
    doc: "a form field struct retrieved from the form, for example: @form[:email]"

  attr :errors, :list, default: []
  attr :checked, :boolean, doc: "the checked flag for checkbox inputs"
  attr :prompt, :string, default: nil, doc: "the prompt for select inputs"
  attr :options, :list, doc: "the options to pass to Phoenix.HTML.Form.options_for_select/2"
  attr :multiple, :boolean, default: false, doc: "the multiple flag for select inputs"

  attr :rest, :global,
    include: ~w(accept autocomplete capture cols disabled form list max maxlength min minlength
                multiple pattern placeholder readonly required rows size step)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(errors, &translate_error(&1)))
    |> assign_new(:name, fn -> if assigns.multiple, do: field.name <> "[]", else: field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <div>
      <label class="flex items-center gap-4 text-sm leading-6 text-zinc-600">
        <input type="hidden" name={@name} value="false" disabled={@rest[:disabled]} />
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@checked}
          class="rounded border-zinc-300 text-zinc-900 focus:ring-0"
          {@rest}
        />
        {@label}
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div>
      <.label for={@id} required={@rest[:required]}>{@label}</.label>
      <select
        id={@id}
        name={@name}
        class="mt-2 block w-full rounded-md border border-gray-300 bg-white shadow-sm focus:border-zinc-400 focus:ring-0 sm:text-sm"
        multiple={@multiple}
        {@rest}
      >
        <option :if={@prompt} value="">{@prompt}</option>
        {Phoenix.HTML.Form.options_for_select(@options, @value)}
      </select>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div>
      <.label for={@id} required={@rest[:required]}>{@label}</.label>
      <textarea
        id={@id}
        name={@name}
        phx-mounted={JS.ignore_attributes(["style"])}
        class={[
          "mt-2 block w-full rounded-lg text-zinc-900 focus:ring-0 sm:text-sm sm:leading-6",
          @errors == [] && "border-zinc-300 focus:border-zinc-400",
          @errors != [] && "border-rose-400 focus:border-rose-400"
        ]}
        {@rest}
      >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  # All other inputs text, datetime-local, url, password, etc. are handled here...
  def input(assigns) do
    ~H"""
    <div>
      <.label for={@id} required={@rest[:required]}>{@label}</.label>
      <input
        type={@type}
        name={@name}
        id={@id}
        value={Phoenix.HTML.Form.normalize_value(@type, @value)}
        class={[
          "mt-2 block w-full rounded-lg text-zinc-900 focus:ring-0 sm:text-sm sm:leading-6",
          @errors == [] && "border-zinc-300 focus:border-zinc-400",
          @errors != [] && "border-rose-400 focus:border-rose-400"
        ]}
        {@rest}
      />
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  @doc """
  Renders a label.
  """
  attr :for, :string, default: nil
  attr :required, :boolean, default: false
  slot :inner_block, required: true

  def label(assigns) do
    ~H"""
    <label for={@for} class="block text-sm font-semibold leading-6 text-zinc-800">
      {render_slot(@inner_block)}
      <span :if={@required} class="text-rose-600 ml-1" aria-label="required">*</span>
    </label>
    """
  end

  @doc """
  Generates a generic error message.
  """
  slot :inner_block, required: true

  def error(assigns) do
    ~H"""
    <p class="mt-3 flex gap-3 text-sm leading-6 text-rose-600">
      <.icon name="hero-exclamation-circle-mini" class="mt-0.5 h-5 w-5 flex-none" />
      {render_slot(@inner_block)}
    </p>
    """
  end

  @doc """
  Renders a header with title.
  """
  attr :class, :string, default: nil

  slot :inner_block, required: true
  slot :subtitle
  slot :actions

  def header(assigns) do
    ~H"""
    <header class={[@actions != [] && "flex items-center justify-between gap-6", @class]}>
      <div>
        <h1 class="text-lg font-semibold leading-8 text-zinc-800">
          {render_slot(@inner_block)}
        </h1>
        <p :if={@subtitle != []} class="mt-2 text-sm leading-6 text-zinc-600">
          {render_slot(@subtitle)}
        </p>
      </div>
      <div class="flex-none">{render_slot(@actions)}</div>
    </header>
    """
  end

  @doc ~S"""
  Renders a table with generic styling.

  ## Examples

      <.table id="users" rows={@users}>
        <:col :let={user} label="id">{user.id}</:col>
        <:col :let={user} label="username">{user.username}</:col>
      </.table>
  """
  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, default: nil, doc: "the function for generating the row id"
  attr :row_click, :any, default: nil, doc: "the function for handling phx-click on each row"

  attr :row_item, :any,
    default: &Function.identity/1,
    doc: "the function for mapping each row before calling the :col and :action slots"

  slot :col, required: true do
    attr :label, :string
  end

  slot :action, doc: "the slot for showing user actions in the last table column"

  def table(assigns) do
    assigns =
      with %{rows: %Phoenix.LiveView.LiveStream{}} <- assigns do
        assign(assigns, row_id: assigns.row_id || fn {id, _item} -> id end)
      end

    ~H"""
    <div class="overflow-y-auto px-4 sm:overflow-visible sm:px-0">
      <table class="w-[40rem] mt-11 sm:w-full">
        <thead class="text-sm text-left leading-6 text-zinc-500 sticky top-0">
          <tr>
            <th :for={col <- @col} class="p-0 pb-4 pr-6 font-normal">{col[:label]}</th>
            <th :if={@action != []} class="relative p-0 pb-4">
              <span class="sr-only">Actions</span>
            </th>
          </tr>
        </thead>
        <tbody
          id={@id}
          phx-update={match?(%Phoenix.LiveView.LiveStream{}, @rows) && "stream"}
          class="relative divide-y divide-zinc-100 border-t border-zinc-200 text-sm leading-6 text-zinc-700"
        >
          <tr :for={row <- @rows} id={@row_id && @row_id.(row)} class="group hover:bg-zinc-50">
            <td
              :for={{col, i} <- Enum.with_index(@col)}
              phx-click={@row_click && @row_click.(row)}
              class={["relative p-0", @row_click && "hover:cursor-pointer"]}
            >
              <div class="block py-4 pr-6">
                <span class="absolute -inset-y-px right-0 -left-4 group-hover:bg-zinc-50 sm:rounded-l-xl" />
                <span class={["relative", i == 0 && "font-semibold text-zinc-900"]}>
                  {render_slot(col, @row_item.(row))}
                </span>
              </div>
            </td>
            <td :if={@action != []} class="relative w-14 p-0">
              <div class="relative whitespace-nowrap py-4 text-right text-sm font-medium">
                <span class="absolute -inset-y-px -right-4 left-0 group-hover:bg-zinc-50 sm:rounded-r-xl" />
                <span
                  :for={action <- @action}
                  class="relative ml-4 font-semibold leading-6 text-zinc-900 hover:text-zinc-700"
                >
                  {render_slot(action, @row_item.(row))}
                </span>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  attr :rows, :list, required: true
  attr :row_click, :any, default: nil, doc: "the function for handling phx-click on each row"
  attr :meta, Flop.Meta, required: true
  attr :path, :any, default: nil

  slot :col, required: true do
    attr :label, :string
    attr :field, :atom
  end

  slot :action, doc: "the slot for showing user actions in the last table column"

  def flopTable(assigns) do
    assigns =
      assign(
        assigns,
        :opts,
        symbol_asc: Phoenix.HTML.raw(~s(<span class="hero-arrow-up w-5" />)),
        symbol_desc: Phoenix.HTML.raw(~s(<span class="hero-arrow-down w-5" />)),
        symbol_unsorted: Phoenix.HTML.raw(~s(<span class="hero-chevron-up-down w-5" />)),
        thead_attrs: [class: "sticky top-0 bg-white"],
        thead_th_attrs: [class: "whitespace-nowrap"],
        tbody_tr_attrs: [class: "group hover:bg-zinc-50 cursor-pointer"],
        table_attrs: [class: "w-full"]
      )

    ~H"""
    <Flop.Phoenix.table
      meta={@meta}
      path={@path}
      items={@rows}
      row_click={@row_click}
      opts={@opts}
    >
      <:col :let={item} :for={col <- @col} {col}>
        {render_slot(col, item)}
      </:col>
      <:action :let={item} :for={action <- @action} {action}>
        {render_slot(action, item)}
      </:action>
    </Flop.Phoenix.table>
    <.pagination meta={@meta} path={@path} />
    """
  end

  attr :meta, Flop.Meta, required: true
  attr :path, :any, default: nil
  attr :target, :string, default: nil

  defp pagination(assigns) do
    ~H"""
    <Flop.Phoenix.pagination
      meta={@meta}
      path={@path}
      target={@target}
      aria-label="Pagination"
      page_link_aria_label_fun={&"#{&1}ページ目へ"}
      class="flex gap-2 items-center justify-center mt-10"
      page_list_attrs={[class: "flex gap-1"]}
      page_list_item_attrs={[
        class: "relative px-4 py-2 rounded-lg hover:bg-zinc-100 hover:text-zinc-900"
      ]}
      page_link_attrs={[class: "after:absolute after:inset-0"]}
      current_page_link_attrs={[class: "after:absolute after:inset-0 font-semibold text-zinc-900"]}
      disabled_link_attrs={[class: "text-zinc-400"]}
    >
      <:previous attrs={[class: "relative"]}>
        <div class="after:absolute after:inset-0 p-2 rounded-lg hover:bg-zinc-100">
          <.icon name="hero-chevron-left" class="w-5 h-5" />
        </div>
      </:previous>
      <:next attrs={[class: "relative order-last"]}>
        <div class="after:absolute after:inset-0 p-2 rounded-lg hover:bg-zinc-100">
          <.icon name="hero-chevron-right" class="w-5 h-5" />
        </div>
      </:next>
    </Flop.Phoenix.pagination>
    """
  end

  def not_empty_filter(),
    do: [type: "select", prompt: "Any", options: [{"Yes", true}, {"No", false}], op: :not_empty]

  def boolean_filter(),
    do: [type: "select", prompt: "Any", options: [{"Yes", true}, {"No", false}]]

  attr :fields, :list, required: true
  attr :meta, Flop.Meta, required: true
  attr :id, :string, default: nil
  attr :on_change, :string, default: "update-filter"
  attr :target, :string, default: nil

  def filter_form(%{meta: meta} = assigns) do
    assigns = assign(assigns, form: Phoenix.Component.to_form(meta))

    ~H"""
    <details class="w-full mx-auto mb-2 mt-1" phx-mounted={JS.ignore_attributes(["open"])}>
      <summary class="cursor-pointer select-none py-2 px-4 bg-zinc-100 hover:bg-zinc-200 rounded-lg text-sm font-semibold text-zinc-800 flex items-center gap-2">
        <.icon name="hero-funnel" class="w-4 h-4" /> Filter
      </summary>
      <div class="mt-1 px-2">
        <.form
          for={@form}
          id={@id}
          phx-target={@target}
          phx-change={@on_change}
          phx-submit={@on_change}
          class="flex flex-col sm:flex-row sm:flex-wrap gap-3 items-stretch sm:items-end justify-center"
        >
          <Flop.Phoenix.filter_fields :let={i} form={@form} fields={@fields}>
            <.input
              phx-debounce={120}
              field={i.field}
              label={i.label}
              type={i.type}
              {i.rest}
            />
          </Flop.Phoenix.filter_fields>

          <.input
            id="filter-form-page-size"
            label="Per Page"
            name="page_size"
            value={@meta.page_size}
            type="number"
            min="1"
            max={Flop.get_option(:max_limit, for: @meta.schema) || Flop.get_option(:max_limit, [])}
          />

          <.button type="button" phx-click="clear-filter">
            Clear
          </.button>
        </.form>
      </div>
    </details>
    """
  end

  @doc """
  Renders a data list.

  ## Examples

      <.list>
        <:item title="Title">{@post.title}</:item>
        <:item title="Views">{@post.views}</:item>
      </.list>
  """
  slot :item, required: true do
    attr :title, :string, required: true
  end

  def list(assigns) do
    ~H"""
    <div class="mt-14">
      <dl class="-my-4 divide-y divide-zinc-100">
        <div :for={item <- @item} class="flex gap-4 py-4 text-sm leading-6 sm:gap-8">
          <dt class="w-1/4 flex-none text-zinc-500">{item.title}</dt>
          <dd class="text-zinc-700">{render_slot(item)}</dd>
        </div>
      </dl>
    </div>
    """
  end

  @doc """
  Renders a back navigation link.

  ## Examples

      <.back navigate={~p"/posts"}>Back to posts</.back>
  """
  attr :navigate, :any, required: true
  slot :inner_block, required: true

  def back(assigns) do
    ~H"""
    <div class="mt-16">
      <.link
        navigate={@navigate}
        class="text-sm font-semibold leading-6 text-zinc-900 hover:text-zinc-700"
      >
        <.icon name="hero-arrow-left-solid" class="h-3 w-3" />
        {render_slot(@inner_block)}
      </.link>
    </div>
    """
  end

  @doc """
  Renders a [Heroicon](https://heroicons.com).

  Heroicons come in three styles – outline, solid, and mini.
  By default, the outline style is used, but solid and mini may
  be applied by using the `-solid` and `-mini` suffix.

  You can customize the size and colors of the icons by setting
  width, height, and background color classes.

  Icons are extracted from the `deps/heroicons` directory and bundled within
  your compiled app.css by the plugin in your `assets/tailwind.config.js`.

  ## Examples

      <.icon name="hero-x-mark-solid" />
      <.icon name="hero-arrow-path" class="ml-1 w-3 h-3 animate-spin" />
  """
  attr :name, :string, required: true
  attr :class, :string, default: nil

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} />
    """
  end

  ## JS Commands

  def show(js \\ %JS{}, selector) do
    JS.show(js,
      to: selector,
      time: 300,
      transition:
        {"transition-all transform ease-out duration-300",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95",
         "opacity-100 translate-y-0 sm:scale-100"}
    )
  end

  def hide(js \\ %JS{}, selector) do
    JS.hide(js,
      to: selector,
      time: 200,
      transition:
        {"transition-all transform ease-in duration-200",
         "opacity-100 translate-y-0 sm:scale-100",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"}
    )
  end

  def show_modal(js \\ %JS{}, id) when is_binary(id) do
    js
    |> JS.show(to: "##{id}")
    |> JS.show(
      to: "##{id}-bg",
      time: 300,
      transition: {"transition-all transform ease-out duration-300", "opacity-0", "opacity-100"}
    )
    |> show("##{id}-container")
    |> JS.add_class("overflow-hidden", to: "html")
    |> JS.add_class("overflow-hidden", to: "body")
    |> JS.focus_first(to: "##{id}-content")
  end

  def hide_modal(js \\ %JS{}, id) do
    js
    |> JS.hide(
      to: "##{id}-bg",
      transition: {"transition-all transform ease-in duration-200", "opacity-100", "opacity-0"}
    )
    |> hide("##{id}-container")
    |> JS.hide(to: "##{id}", transition: {"block", "block", "hidden"})
    |> JS.remove_class("overflow-hidden", to: "html")
    |> JS.remove_class("overflow-hidden", to: "body")
    |> JS.pop_focus()
  end

  @doc """
  Translates an error message using gettext.
  """
  def translate_error({msg, opts}) do
    # You can make use of gettext to translate error messages by
    # uncommenting and adjusting the following code:

    # if count = opts[:count] do
    #   Gettext.dngettext(HackScraperWeb.Gettext, "errors", msg, msg, count, opts)
    # else
    #   Gettext.dgettext(HackScraperWeb.Gettext, "errors", msg, opts)
    # end

    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end

  @doc """
  Translates the errors for a field from a keyword list of errors.
  """
  def translate_errors(errors, field) when is_list(errors) do
    for {^field, {msg, opts}} <- errors, do: translate_error({msg, opts})
  end

  @doc """
  Renders an image input that supports both a URL text field and drag-and-drop file upload.
  """
  attr :field, Phoenix.HTML.FormField, required: true
  attr :upload, Phoenix.LiveView.UploadConfig, required: true
  attr :target, :any, default: nil
  attr :label, :string, default: "Image"

  def image_upload_input(assigns) do
    ~H"""
    <div class="space-y-3">
      <.input
        field={@field}
        type="text"
        label={@label}
        placeholder="Paste image URL here..."
        class="mb-2"
      />

      <div class="relative">
        <div class="absolute inset-0 flex items-center" aria-hidden="true">
          <div class="w-full border-t border-zinc-300"></div>
        </div>
        <div class="relative flex justify-center text-sm">
          <span class="bg-white px-2 text-zinc-500">or</span>
        </div>
      </div>

      <%!-- Drag & Drop Zone --%>
      <label
        phx-drop-target={@upload.ref}
        class="relative flex flex-col items-center justify-center w-full p-6 transition-all duration-200 border-2 border-dashed rounded-lg cursor-pointer group hover:border-zinc-500 hover:bg-zinc-50 border-zinc-300 bg-white"
      >
        <.live_file_input upload={@upload} class="sr-only" />

        <div :if={Enum.empty?(@upload.entries)} class="text-center pointer-events-none">
          <.icon
            name="hero-cloud-arrow-up"
            class="w-12 h-12 mb-1 text-zinc-400 group-hover:text-zinc-500"
          />
          <div class="flex flex-col items-center text-sm text-zinc-600">
            <span class="font-semibold text-blue-500 group-hover:text-blue-600">
              Click to upload
            </span>
            <p class="mt-1">or drag and drop</p>
          </div>
        </div>

        <%!-- Preview with Upload Progress --%>
        <div :for={entry <- @upload.entries} class="w-full">
          <.live_img_preview entry={entry} class="max-h-32 mx-auto rounded-lg shadow-sm" />

          <div class="mt-2 space-y-1">
            <%!-- Progress Bar --%>
            <div class="flex items-center gap-3">
              <div class="flex-1">
                <div class="w-full bg-zinc-200 rounded-full h-2 overflow-hidden">
                  <div
                    class="bg-blue-600 h-2 transition-all duration-300 rounded-full"
                    style={"width: #{entry.progress}%"}
                  >
                  </div>
                </div>
              </div>
              <span class="text-sm font-medium text-zinc-700">
                {entry.progress}%
              </span>
              <button
                type="button"
                phx-target={@target}
                phx-click="cancel-upload"
                phx-value-ref={entry.ref}
                class="p-1 text-zinc-400 hover:text-red-600 transition-colors"
                aria-label="Remove image"
              >
                <.icon name="hero-x-mark" class="h-5 w-5" />
              </button>
            </div>

            <p
              :for={err <- upload_errors(@upload, entry)}
              class="text-sm text-red-600 flex items-center gap-1"
            >
              <.icon name="hero-x-circle-mini" class="h-5 w-5" />
              {error_to_string(err)}
            </p>
          </div>
        </div>
      </label>
    </div>
    """
  end

  defp error_to_string(:too_large), do: "file is too large"
  defp error_to_string(:not_accepted), do: "unacceptable file type"
  defp error_to_string(:too_many_files), do: "you have selected too many files"
  defp error_to_string(_), do: "invalid upload"
end
