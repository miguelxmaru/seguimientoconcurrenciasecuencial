defmodule DescuentosCarritos do
  defmodule Carrito do
    defstruct [:id, :items, :cupon]
  end

  def aplicar_descuentos(%Carrito{id: id, items: items, cupon: cupon}) do
    :timer.sleep(Enum.random(5..15))

    total = Enum.reduce(items, 0, fn item, acc -> acc + item.precio end)

    # Reglas simples de descuento
    total = case cupon do
      "10OFF" -> total * 0.90
      "20OFF" -> total * 0.80
      _ -> total
    end

    {id, total}
  end

  def procesar_secuencial(carritos) do
    Enum.map(carritos, &aplicar_descuentos/1)
  end

  def procesar_concurrente(carritos) do
    Enum.map(carritos, fn carrito ->
      Task.async(fn -> aplicar_descuentos(carrito) end)
    end)
    |> Task.await_many()
  end

  def lista_carritos do
    [
      %Carrito{id: "C1", items: [%{precio: 100}, %{precio: 50}], cupon: "10OFF"},
      %Carrito{id: "C2", items: [%{precio: 200}, %{precio: 75}], cupon: "20OFF"},
      %Carrito{id: "C3", items: [%{precio: 150}], cupon: nil}
    ]
  end

  def iniciar do
    carritos = lista_carritos()

    IO.puts("SECUENCIAL:")
    {tiempo_sec, resultados_sec} = :timer.tc(fn -> procesar_secuencial(carritos) end)
    Enum.each(resultados_sec, fn {id, total} -> IO.puts("  #{id}: $#{total}") end)

    IO.puts("CONCURRENTE:")
    {tiempo_conc, resultados_conc} = :timer.tc(fn -> procesar_concurrente(carritos) end)
    Enum.each(resultados_conc, fn {id, total} -> IO.puts("  #{id}: $#{total}") end)

    speedup = tiempo_sec / tiempo_conc
    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
  end
end

DescuentosCarritos.iniciar()
