defmodule PreparacionPaquetes do
  defmodule Paquete do
    defstruct [:id, :peso, :fragil?]
  end

  def preparar_paquete(%Paquete{id: id, peso: peso, fragil?: fragil}) do
    # Etiquetar
    :timer.sleep(20)
    IO.puts("Etiquetado paquete #{id}")

    # Pesar
    :timer.sleep(15)
    IO.puts("Pesado paquete #{id}: #{peso}kg")

    # Embalar (solo si es frágil)
    if fragil do
      :timer.sleep(25)
      IO.puts("Embalado especial paquete #{id}")
    end

    IO.puts("LISTO paquete #{id}")
    id
  end

  # Versión secuencial
  def preparar_secuencial(paquetes) do
    Enum.map(paquetes, &preparar_paquete/1)
  end

  # Versión concurrente
  def preparar_concurrente(paquetes) do
    Enum.map(paquetes, fn paquete ->
      Task.async(fn -> preparar_paquete(paquete) end)
    end)
    |> Task.await_many()
  end

  def lista_paquetes do
    [
      %Paquete{id: "P001", peso: 2.5, fragil?: true},
      %Paquete{id: "P002", peso: 1.0, fragil?: false},
      %Paquete{id: "P003", peso: 5.0, fragil?: true},
      %Paquete{id: "P004", peso: 0.5, fragil?: false}
    ]
  end

  def iniciar do
    paquetes = lista_paquetes()

    IO.puts("PREPARACIÓN SECUENCIAL:")
    {tiempo_sec, _} = :timer.tc(fn -> preparar_secuencial(paquetes) end)

    IO.puts("\nPREPARACIÓN CONCURRENTE:")
    {tiempo_conc, _} = :timer.tc(fn -> preparar_concurrente(paquetes) end)

    speedup = tiempo_sec / tiempo_conc
    IO.puts("\nSpeedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
  end
end

PreparacionPaquetes.iniciar()
