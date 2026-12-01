defmodule PersonalSiteWeb.BrainfuckLiveTest do
  use PersonalSiteWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "running a cartridge at full speed prints its output and halts", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")

    view |> element("#library-hello") |> render_click()
    view |> element("#speed-6") |> render_click()
    view |> element("#run-button") |> render_click()

    assert eventually(fn -> has_element?(view, "#crt-status", "HALTED") end)
    assert has_element?(view, "#crt-output", "Hello World!")
    assert has_element?(view, "#run-button[disabled]")
  end

  test "the cart query param picks the inserted cartridge, and the rack keeps it in sync",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck?cart=reverse")
    assert has_element?(view, "#inserted-cart", "Reverse")

    view |> element("#library-rot13") |> render_click()
    assert_patch(view, ~p"/brainfuck?cart=rot13")
    assert has_element?(view, "#inserted-cart", "ROT13")

    {:ok, view, _html} = live(conn, ~p"/brainfuck?cart=nope")
    assert has_element?(view, "#inserted-cart", "Hello World")
  end

  test "hiding the page pauses a running program and never resumes it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")
    view |> element("#run-button") |> render_click()
    assert has_element?(view, "#crt-status", "RUNNING")

    view |> element("#brainjuice") |> render_hook("pause", %{})
    view |> element("#brainjuice") |> render_hook("pause", %{})
    paused_at = steps(view)
    Process.sleep(300)

    assert has_element?(view, "#crt-status", "PAUSED")
    assert steps(view) == paused_at
  end

  for {source, limit} <- [{"+[>+]", "TAPE LIMIT"}, {"+[.]", "OUTPUT LIMIT"}] do
    test "#{source} runs into the #{limit} and stops with an error", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/brainfuck")
      view |> element("#inserted-cart") |> render_click()
      view |> form("#cart-form", cart: %{source: unquote(source)}) |> render_submit()
      view |> element("#speed-6") |> render_click()
      view |> element("#run-button") |> render_click()

      assert eventually(fn -> has_element?(view, "#crt-status", "ERROR") end)
      assert has_element?(view, "#crt-error", unquote(limit))
      assert has_element?(view, "#run-button[disabled]")
    end
  end

  test "a program that loops forever without growing keeps running", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")
    view |> element("#inserted-cart") |> render_click()
    view |> form("#cart-form", cart: %{source: "+[>+<]"}) |> render_submit()
    view |> element("#speed-6") |> render_click()
    view |> element("#run-button") |> render_click()

    assert eventually(fn -> steps(view) > 300 end)
    assert has_element?(view, "#crt-status", "RUNNING")
  end

  test "stepping reads the cartridge input one byte at a time", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")
    view |> element("#library-reverse") |> render_click()

    view |> element("#step-button") |> render_click()
    assert has_element?(view, ~s(#crt-input[value="brainjuice"]))
    view |> element("#step-button") |> render_click()
    assert has_element?(view, ~s(#crt-input[value="rainjuice"]))

    step_until_halted(view)
    assert has_element?(view, "#crt-output", "eciujniarb")
  end

  test "the input boxes show newlines as \\n and turn a typed \\n back into one",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck?cart=aoc-day1")
    assert view |> element("#crt-input") |> render() =~ ~S(value="7\n3\n7)

    view |> element("#library-reverse") |> render_click()
    view |> form("#crt-form") |> render_change(%{"_target" => ["input"], "input" => "ab\\ncd"})
    step_until_halted(view)
    assert render(view) =~ "dc\nba"
  end

  test "a cartridge with unbalanced brackets is rejected and stays in the editor", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")

    view |> element("#inserted-cart") |> render_click()
    view |> form("#cart-form", cart: %{source: "+[>+<-]]"}) |> render_submit()

    assert has_element?(view, "#cart-error", "no matching [ for ]")
    assert has_element?(view, "#cart-editor")
  end

  test "editing the program on the screen reloads it, and unbalanced brackets light the error",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")

    view
    |> form("#crt-form")
    |> render_change(%{"_target" => ["source"], "source" => "+[>+<-]]"})

    assert has_element?(view, "#crt-error", "NO MATCHING [ FOR ]")
    assert has_element?(view, "#run-button[disabled]")

    view
    |> form("#crt-form")
    |> render_change(%{"_target" => ["source"], "source" => ",.,."})

    view
    |> form("#crt-form")
    |> render_change(%{"_target" => ["input"], "input" => "ok"})

    refute has_element?(view, "#crt-error")
    step_until_halted(view)
    assert has_element?(view, "#crt-output", "ok")
  end

  test "a # breakpoint pauses a running program, and Run resumes after it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")

    view
    |> form("#crt-form")
    |> render_change(%{"_target" => ["source"], "source" => "++#+"})

    view |> element("#speed-6") |> render_click()
    view |> element("#run-button") |> render_click()
    assert eventually(fn -> has_element?(view, "#crt-status", "BREAK") end)
    assert {steps(view), cell(view)} == {3, 2}
    assert has_element?(view, ~s(#crt-listing[data-cursor="2"]))

    view |> element("#run-button") |> render_click()
    assert eventually(fn -> has_element?(view, "#crt-status", "HALTED") end)
    assert {steps(view), cell(view)} == {4, 3}
  end

  test "the bits switch picks the cell size, and a cartridge sets it when inserted",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")
    edit_source(view, "-")
    view |> element("#step-button") |> render_click()
    assert cell(view) == 255

    view |> element("#cell-switch") |> render_click()
    assert has_element?(view, ~s(#cell-switch[aria-checked="true"]))
    assert steps(view) == 0
    view |> element("#step-button") |> render_click()
    assert cell(view) == 4_294_967_295

    view |> element("#library-hello") |> render_click()
    assert has_element?(view, ~s(#cell-switch[aria-checked="false"]))

    view |> element("#library-blank") |> render_click()
    assert has_element?(view, ~s(#cell-switch[aria-checked="true"]))
  end

  test "moving the head left of cell 0 stops the console with an error", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")

    view |> element("#inserted-cart") |> render_click()
    view |> form("#cart-form", cart: %{name: "Fall off", source: "+<+"}) |> render_submit()
    refute has_element?(view, "#cart-editor")

    view |> element("#step-button") |> render_click()
    view |> element("#step-button") |> render_click()

    assert has_element?(view, "#crt-error", "TAPE HEAD MOVED LEFT OF 0")
    assert has_element?(view, "#step-button[disabled]")
    assert has_element?(view, ~s(#readout-cell [aria-label="Cell 1"]))
  end

  test "loading a technique from the manual inserts it as a cartridge", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/brainfuck")

    view |> element("#manual-booklet") |> render_click()
    view |> element("#load-technique-3") |> render_click()

    refute has_element?(view, "#manual")
    assert has_element?(view, "#inserted-cart", "Multiply to save keystrokes")
    step_until_halted(view)
    assert has_element?(view, "#crt-output", "A")
  end

  defp step_until_halted(view, limit \\ 500) do
    Enum.reduce_while(1..limit, nil, fn _, _ ->
      if has_element?(view, "#step-button[disabled]") do
        {:halt, :ok}
      else
        view |> element("#step-button") |> render_click()
        {:cont, nil}
      end
    end)
  end

  defp edit_source(view, source) do
    view |> form("#crt-form") |> render_change(%{"_target" => ["source"], "source" => source})
  end

  defp steps(view), do: readout(view, "step", "Step")
  defp cell(view), do: readout(view, "cell", "Cell")

  defp readout(view, id, label) do
    view
    |> element("#readout-#{id} [role=img]")
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.attribute("aria-label")
    |> hd()
    |> String.replace_prefix("#{label} ", "")
    |> String.to_integer()
  end

  defp eventually(check, attempts \\ 60) do
    cond do
      check.() -> true
      attempts == 0 -> false
      true -> Process.sleep(50) && eventually(check, attempts - 1)
    end
  end
end
