defmodule RenderPlantillas do
  defmodule Tpl do
    defstruct [:id, :nombre, :vars]
  end

  def renderizar_plantilla(%Tpl{id: id, nombre: nombre, vars: vars}) do
    # Simular costo según tamaño de la plantilla
    costo = String.length(nombre) * 2 + map_size(vars) * 3
    :timer.sleep(costo)

    html = nombre
    |> String.replace("{nombre}", vars[:nombre] || "")
    |> String.replace("{email}", vars[:email] || "")
    |> String.replace("{plan}", vars[:plan] || "")

    {id, html}
  end

  # Versión secuencial
  def render_secuencial(plantillas) do
    Enum.map(plantillas, &renderizar_plantilla/1)
  end

  # Versión concurrente
  def render_concurrente(plantillas) do
    Enum.map(plantillas, fn plantilla ->
      Task.async(fn -> renderizar_plantilla(plantilla) end)
    end)
    |> Task.await_many()
  end

  def lista_plantillas do
    [
      %Tpl{id: 1, nombre: "Hola {nombre}, bienvenido a {plan}", vars: %{nombre: "Ana", plan: "Premium"}},
      %Tpl{id: 2, nombre: "Confirmación: {email}", vars: %{email: "user@test.com"}},
      %Tpl{id: 3, nombre: "Factura {plan}", vars: %{plan: "Básico"}},
      %Tpl{id: 4, nombre: "Recordatorio para {nombre}", vars: %{nombre: "Carlos"}}
    ]
  end

  def iniciar do
    plantillas = lista_plantillas()

    IO.puts("RENDER SECUENCIAL:")
    {tiempo_sec, resultados_sec} = :timer.tc(fn -> render_secuencial(plantillas) end)
    Enum.each(resultados_sec, fn {id, html} -> IO.puts("  #{id}: #{html}") end)

    IO.puts("\nRENDER CONCURRENTE:")
    {tiempo_conc, resultados_conc} = :timer.tc(fn -> render_concurrente(plantillas) end)
    Enum.each(resultados_conc, fn {id, html} -> IO.puts("  #{id}: #{html}") end)

    speedup = tiempo_sec / tiempo_conc
    IO.puts("\nSpeedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
  end
end

RenderPlantillas.iniciar()
