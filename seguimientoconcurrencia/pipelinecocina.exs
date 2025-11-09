defmodule Pipelinecocina do
  defmodule Orden do
    defstruct [:id, :item, :prep_ms]
  end

  def preparar_orden(%Orden{id: id, item: item, prep_ms: prep_ms}) do
    :timer.sleep(prep_ms)
    ticket = "Ticket_#{id}: #{item} listo en #{prep_ms}ms"
    IO.puts(ticket)
    ticket
  end

  # Procesa una por una secuencial
  def preparar_secuencial(ordenes) do
    Enum.map(ordenes, &preparar_orden/1)
  end

  # Procesa las órdenes concurrentemente
  def preparar_concurrente(ordenes) do
    Enum.map(ordenes, fn orden ->
      Task.async(fn -> preparar_orden(orden) end)
    end)
    |> Task.await_many()
  end

  def lista_ordenes do
    [
      %Orden{id: 1, item: "Café Americano", prep_ms: 500},
      %Orden{id: 2, item: "Capuchino", prep_ms: 800},
      %Orden{id: 3, item: "Sandwich", prep_ms: 1200},
      %Orden{id: 4, item: "Té Verde", prep_ms: 400}
    ]
  end

   def iniciar do
    ordenes = lista_ordenes()

    IO.puts("PREPARACIÓN SECUENCIAL:")

    {tiempo_secuencial, tickets_secuencial} = :timer.tc(fn ->
      preparar_secuencial(ordenes)
    end)

    IO.puts("\n" |> String.duplicate(4))

    IO.puts("PREPARACIÓN CONCURRENTE:")

    {tiempo_concurrente, tickets_concurrente} = :timer.tc(fn ->
      preparar_concurrente(ordenes)
    end)

    #Calcular speedup
    speedup = tiempo_secuencial / tiempo_concurrente

    IO.puts("\n" |> String.duplicate(5))
    IO.puts("RESUMEN DE PERFORMANCE:")
    IO.puts("Tiempo secuencial: #{tiempo_secuencial / 1000} ms")
    IO.puts("Tiempo concurrente: #{tiempo_concurrente / 1000} ms")
    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Total órdenes procesadas: #{length(ordenes)}")

    IO.puts("Tickets generados (secuencial): #{length(tickets_secuencial)}")
    IO.puts("Tickets generados (concurrente): #{length(tickets_concurrente)}")
    IO.puts("Resultados iguales: #{tickets_secuencial == tickets_concurrente}")
  end
end

Pipelinecocina.iniciar()
