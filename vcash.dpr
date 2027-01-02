program vcash;

{ SPDX-License-Identifier: MPL-2.0 }
{ Copyright (c) Alejandro Laorden Hidalgo. }
uses
  inLibTpvMvcIntf in
    'src\Caja\Lib\Contratos\inLibTpvMvcIntf.pas',
  inLibControladorVentaTpv in
    'src\Caja\Lib\Controladores\inLibControladorVentaTpv.pas',
  UniDataModeloPreparacionVentaTpv in
    'src\Caja\DataModules\Modelos\UniDataModeloPreparacionVentaTpv.pas',
  inLibMantenimientoMvcIntf in
    'src\Lib\inLibMantenimientoMvcIntf.pas',
  inLibControladorMantenimiento in
    'src\Lib\inLibControladorMantenimiento.pas',
  UniDataModeloMantenimiento in
    'src\DataModules\UniDataModeloMantenimiento.pas',
  inLibReparacionesEvidencias in
    'src\Lib\inLibReparacionesEvidencias.pas',
  inLibReparacionesMovimientos in
    'src\Lib\inLibReparacionesMovimientos.pas',
  UniDataReparacionesMovimientos in
    'src\DataModules\UniDataReparacionesMovimientos.pas',
  inLibTrabajosCortinas in
    'src\Lib\inLibTrabajosCortinas.pas',
  UniDataTrabajosCortinas in
    'src\DataModules\UniDataTrabajosCortinas.pas',
  inMtoModalTrabajoCortina in
    'src\Modals\inMtoModalTrabajoCortina.pas',
  UniDataReparacionesPrendas in
    'src\DataModules\UniDataReparacionesPrendas.pas',
  inMtoCajaPrendasReparacionVcl in
    'src\Caja\Forms\Ventas\inMtoCajaPrendasReparacionVcl.pas',
  inMtoModalPrendaReparacion in
    'src\Modals\inMtoModalPrendaReparacion.pas',
  UniDataReparacionesVentaTpv in
    'src\DataModules\UniDataReparacionesVentaTpv.pas',
  UniDataReparacionesArticuloServicio in
    'src\DataModules\UniDataReparacionesArticuloServicio.pas',
  inMtoModalAvisoReparacion in
    'src\Modals\inMtoModalAvisoReparacion.pas',
  inLibCorreoReparaciones in 'src\Lib\inLibCorreoReparaciones.pas',
  inMtoReparacionesFasesVcl in
    'src\Forms\inMtoReparacionesFasesVcl.pas',
  inLibReparacionesFases in 'src\Lib\inLibReparacionesFases.pas',
  UniDataReparacionesFases in
    'src\DataModules\UniDataReparacionesFases.pas',
  inMtoModalEvidenciaReparacion in
    'src\Modals\inMtoModalEvidenciaReparacion.pas',
  inMtoModalMovimientoReparacion in
    'src\Modals\inMtoModalMovimientoReparacion.pas',
  inMtoReparacionesSeguimientoVcl in
    'src\Forms\inMtoReparacionesSeguimientoVcl.pas',
  UniDataRetiradaLotesLecturas in
    'src\DataModules\UniDataRetiradaLotesLecturas.pas',
  UniDataRetiradaLotesRepositorio in
    'src\DataModules\UniDataRetiradaLotesRepositorio.pas',
  inLibMsgRetiradaLotes in
    'src\Lib\inLibMsgRetiradaLotes.pas',
  inLibRetiradaLotes in
    'src\Lib\inLibRetiradaLotes.pas',
  inLibRetiradaLotesIntf in
    'src\Lib\inLibRetiradaLotesIntf.pas',
  inLibRetiradaLotesTicket in
    'src\Lib\inLibRetiradaLotesTicket.pas',
  inMtoModalRetiradaLotes in
    'src\Modals\inMtoModalRetiradaLotes.pas',
  inMtoModalBajasSinLote in
    'src\Modals\inMtoModalBajasSinLote.pas',
  inMtoModalPreciosTarifaSesion in
    'src\Modals\inMtoModalPreciosTarifaSesion.pas',
  inMtoModalPreciosTallaSesion in
    'src\Modals\inMtoModalPreciosTallaSesion.pas',
  inLibComprasSesionesTrazabilidad in
    'src\Lib\inLibComprasSesionesTrazabilidad.pas',
  UniDataComprasSesionesPropiedades in
    'src\DataModules\UniDataComprasSesionesPropiedades.pas',
  inLibMsgBarrasSesion in
    'src\Lib\inLibMsgBarrasSesion.pas',
  inLibCodigosBarrasSesion in
    'src\Lib\inLibCodigosBarrasSesion.pas',
  UniDataCodigosBarrasSesion in
    'src\DataModules\UniDataCodigosBarrasSesion.pas',
  inMtoModalCsvBarrasSesion in
    'src\Modals\inMtoModalCsvBarrasSesion.pas',
  inMtoComprasSesionesBarrasVcl in
    'src\Forms\inMtoComprasSesionesBarrasVcl.pas',
  inMtoComprasSesionesPropiedadesVcl in
    'src\Forms\inMtoComprasSesionesPropiedadesVcl.pas',
  inMtoComprasSesionesTrazabilidadVcl in
    'src\Forms\inMtoComprasSesionesTrazabilidadVcl.pas',
  inLibMsgPresupuestos in
    'src\Lib\inLibMsgPresupuestos.pas',
  inMtoPresupuestos in
    'src\Forms\inMtoPresupuestos.pas',
  UniDataPresupuestos in
    'src\DataModules\UniDataPresupuestos.pas',
  UniDataPresupuestosSql in
    'src\DataModules\UniDataPresupuestosSql.pas',
  UniDataStockConversionAlbaran in
    'src\DataModules\UniDataStockConversionAlbaran.pas',
  UniDataPresupuestosConversion in
    'src\DataModules\UniDataPresupuestosConversion.pas',
  inLibInformeDocumento in
    'src\Lib\inLibInformeDocumento.pas',
  inLibPresupuestosIntf in
    'src\Lib\inLibPresupuestosIntf.pas',
  UniDataPropiedadesLineasDocumento in
    'src\DataModules\UniDataPropiedadesLineasDocumento.pas',
  UniDataInformeDocumento in
    'src\DataModules\UniDataInformeDocumento.pas',
  inMtoModalImpDocumento in
    'src\Modals\inMtoModalImpDocumento.pas',
  Winapi.Windows,
  Forms,
  MidasLib,
  {$IF CompilerVersion >= 37.0}
  Vcl.Consts in 'src\vcl37\Vcl.Consts.pas',
  {$ELSE}
  {$IFDEF VER350}
  Vcl.Consts in 'src\vcl\Vcl.Consts.pas',
  {$ENDIF }
  {$ENDIF }
  Sysutils,
  Classes,
  dxCore,
  JclDebug,
  JclHookExcept,
  inLibDevExp in 'src\Lib\inLibDevExp.pas',
  inLibComboPais in 'src\Lib\inLibComboPais.pas',
  inLibFuenteFastReport in 'src\Lib\inLibFuenteFastReport.pas',
  inLibFuenteInterfaz in 'src\Lib\inLibFuenteInterfaz.pas',
  inLibTipoCantidad in 'src\Lib\inLibTipoCantidad.pas',
  inLibCalculadoraVcl in 'src\Lib\inLibCalculadoraVcl.pas',
  inLibHojaCalculoIntf in 'src\Lib\inLibHojaCalculoIntf.pas',
  inLibHojaCalculoUtil in 'src\Lib\inLibHojaCalculoUtil.pas',
  inLibHojaCalculoDevEx in 'src\Lib\inLibHojaCalculoDevEx.pas',
  inLibFormatoExcel in 'src\Lib\inLibFormatoExcel.pas',
  inLibFormatoMonetario in 'src\Lib\inLibFormatoMonetario.pas',
  inLibDir in 'src\Lib\inLibDir.pas',
  inLibGlobalVar in 'src\Lib\inLibGlobalVar.pas',
  inLibLogIntf in 'src\Lib\inLibLogIntf.pas',
  inLibRegistroLogNulo in 'src\Lib\inLibRegistroLogNulo.pas',
  inLibConfigCamposIntf in 'src\Lib\inLibConfigCamposIntf.pas',
  inLibRepositoriosPantallaIntf in
    'src\Lib\inLibRepositoriosPantallaIntf.pas',
  inLibCargaMasivaArticulosPersistenciaIntf in
    'src\Lib\inLibCargaMasivaArticulosPersistenciaIntf.pas',
  inLibCargaMasivaArticulosReglas in
    'src\Lib\inLibCargaMasivaArticulosReglas.pas',
  inLibLog in 'src\Lib\inLibLog.pas',
  inLibDiag in 'src\Lib\inLibDiag.pas',
  inLibCadenas in 'src\Lib\inLibCadenas.pas',
  inLibSerieTokenizada in 'src\Lib\inLibSerieTokenizada.pas',
  inLibCifrado in 'src\Lib\inLibCifrado.pas',
  inLibCifradoCopias in 'src\Lib\inLibCifradoCopias.pas',
  inLibClaveUsuario in 'src\Lib\inLibClaveUsuario.pas',
  inLibComandoCopiaSeguridad in 'src\Lib\inLibComandoCopiaSeguridad.pas',
  inMtoComandoCopiaSeguridad in 'src\Core\inMtoComandoCopiaSeguridad.pas',
  inLibComandoRecalculosStock in 'src\Lib\inLibComandoRecalculosStock.pas',
  inMtoComandoRecalculosStock in 'src\Core\inMtoComandoRecalculosStock.pas',
  UniDataRecalculosStockLote in
    'src\DataModules\UniDataRecalculosStockLote.pas',
  inLibLineaComandos in 'src\Lib\inLibLineaComandos.pas',
  inLibSalidaComandos in 'src\Lib\inLibSalidaComandos.pas',
  inLibComandoAyuda in 'src\Lib\inLibComandoAyuda.pas',
  inMtoComandoAyuda in 'src\Core\inMtoComandoAyuda.pas',
  inLibComandoImprimirFacturas in 'src\Lib\inLibComandoImprimirFacturas.pas',
  inMtoComandoImprimirFacturas in 'src\Core\inMtoComandoImprimirFacturas.pas',
  inLibConfiguracionIni in 'src\Lib\inLibConfiguracionIni.pas',
  inLibProteccionCredenciales in 'src\Lib\inLibProteccionCredenciales.pas',
  inLibCredencialUsuarioIni in 'src\Lib\inLibCredencialUsuarioIni.pas',
  inLibNuevoEquipo in 'src\Lib\inLibNuevoEquipo.pas',
  inLibDatasets in 'src\Lib\inLibDatasets.pas',
  inLibValoresAutomaticos in 'src\Lib\inLibValoresAutomaticos.pas',
  inLibUser in 'src\Lib\inLibUser.pas',
  inLibWin in 'src\Lib\inLibWin.pas',
  inLibShowMto in 'src\Lib\inLibShowMto.pas',
  inLibAnfitrionMtoIntf in 'src\Lib\inLibAnfitrionMtoIntf.pas',
  inLibAnfitrionDatosIntf in 'src\Lib\inLibAnfitrionDatosIntf.pas',
  inLibInteraccionDatosIntf in 'src\Lib\inLibInteraccionDatosIntf.pas',
  inLibRegistroPantallas in 'src\Lib\inLibRegistroPantallas.pas',
  inLibVentanaEmbebidaIntf in 'src\Lib\inLibVentanaEmbebidaIntf.pas',
  inLibUnitForm in 'src\Lib\inLibUnitForm.pas',
  inLibMsgComun in 'src\Lib\inLibMsgComun.pas',
  inLibBotonesDetalle in 'src\Lib\inLibBotonesDetalle.pas',
  inLibMsgConfiguracion in 'src\Lib\inLibMsgConfiguracion.pas',
  inLibMsgConexion in 'src\Lib\inLibMsgConexion.pas',
  inLibMsgLogon in 'src\Lib\inLibMsgLogon.pas',
  inLibMsgSql in 'src\Lib\inLibMsgSql.pas',
  inLibMsgSqlSeguro in 'src\Lib\inLibMsgSqlSeguro.pas',
  inLibMsgArticulos in 'src\Lib\inLibMsgArticulos.pas',
  inLibMsgCambioArticuloColor in 'src\Lib\inLibMsgCambioArticuloColor.pas',
  inLibCambioCodigoCliente in 'src\Lib\inLibCambioCodigoCliente.pas',
  inLibMsgCambioCodigoCliente in 'src\Lib\inLibMsgCambioCodigoCliente.pas',
  UniDataCambioCodigoCliente in
    'src\DataModules\UniDataCambioCodigoCliente.pas',
  inMtoModalCambioCodigoCliente in
    'src\Modals\inMtoModalCambioCodigoCliente.pas',
  UniDataAjusteDepositos in 'src\DataModules\UniDataAjusteDepositos.pas',
  inMtoModalAjusteDepositos in 'src\Modals\inMtoModalAjusteDepositos.pas',
  inLibMsgFotos in 'src\Lib\inLibMsgFotos.pas',
  inLibClientesCoincidencias in 'src\Lib\inLibClientesCoincidencias.pas',
  UniDataClientesCoincidencias in
    'src\DataModules\UniDataClientesCoincidencias.pas',
  inLibCambiosTrabajo in 'src\Lib\inLibCambiosTrabajo.pas',
  UniDataCambiosTrabajo in 'src\DataModules\UniDataCambiosTrabajo.pas',
  inMtoModalCambioTrabajo in 'src\Modals\inMtoModalCambioTrabajo.pas',
  inLibMedidasCliente in 'src\Lib\inLibMedidasCliente.pas',
  inLibMsgMedidasCliente in 'src\Lib\inLibMsgMedidasCliente.pas',
  UniDataMedidasCliente in 'src\DataModules\UniDataMedidasCliente.pas',
  inMtoModalMedidasCliente in 'src\Modals\inMtoModalMedidasCliente.pas',
  inMtoModalImpMedidasCliente in 'src\Modals\inMtoModalImpMedidasCliente.pas',
  inLibDireccionesCliente in 'src\Lib\inLibDireccionesCliente.pas',
  UniDataDireccionesCliente in 'src\DataModules\UniDataDireccionesCliente.pas',
  inMtoModalDireccionesCliente in 'src\Modals\inMtoModalDireccionesCliente.pas',
  inMtoDialogoPdfInforme in 'src\Modals\inMtoDialogoPdfInforme.pas',
  inLibDibujoMedidas in 'src\Lib\inLibDibujoMedidas.pas',
  inLibMsgVentas in 'src\Lib\inLibMsgVentas.pas',
  inLibMsgCompras in 'src\Lib\inLibMsgCompras.pas',
  inLibMsgFacturas in 'src\Lib\inLibMsgFacturas.pas',
  inLibMsgCaja in 'src\Lib\inLibMsgCaja.pas',
  inLibMsgTickets in 'src\Lib\inLibMsgTickets.pas',
  inLibMsgIntegraciones in 'src\Lib\inLibMsgIntegraciones.pas',
  inLibMsgVerifactu in 'src\Lib\inLibMsgVerifactu.pas',
  inLibRegistroResourcestringTraducciones in
    'src\Lib\inLibRegistroResourcestringTraducciones.pas',
  inLibRectificativas in 'src\Lib\inLibRectificativas.pas',
  UniDataRectificativasSql in 'src\DataModules\UniDataRectificativasSql.pas',
  inLibNet in 'src\Lib\inLibNet.pas',
  inLibScriptDB in 'src\Lib\inLibScriptDB.pas',
  inLibIBAN in 'src\Lib\inLibIBAN.pas',
  inLibSepaRemesasVenta in 'src\Lib\inLibSepaRemesasVenta.pas',
  inLibSepaRemesasCompra in 'src\Lib\inLibSepaRemesasCompra.pas',
  inLibFacturasLecturasIntf in 'src\Lib\inLibFacturasLecturasIntf.pas',
  UniDataFacturasLecturas in 'src\DataModules\UniDataFacturasLecturas.pas',
  inLibFacturasPersistenciaIntf in 'src\Lib\inLibFacturasPersistenciaIntf.pas',
  UniDataFacturasOperaciones in
    'src\DataModules\UniDataFacturasOperaciones.pas',
  UniDataVerificacionNifRepositorio in
    'src\DataModules\UniDataVerificacionNifRepositorio.pas',
  inLibFacturas in 'src\Lib\inLibFacturas.pas',
  inLibSqlSeguro in 'src\Lib\inLibSqlSeguro.pas',
  inLibMotorFiscalVenta in 'src\Lib\inLibMotorFiscalVenta.pas',
  inLibFacturasServiciosIntf in 'src\Lib\inLibFacturasServiciosIntf.pas',
  UniDataCatalogoSqlValidacion in
    'src\DataModules\UniDataCatalogoSqlValidacion.pas',
  UniDataFacturasRepositorio in
    'src\DataModules\UniDataFacturasRepositorio.pas',
  inLibFacturasValidacionFiscal in 'src\Lib\inLibFacturasValidacionFiscal.pas',
  inLibFacturasValidacionCabecera in
    'src\Lib\inLibFacturasValidacionCabecera.pas',
  inLibFacturasValidacionDatos in 'src\Lib\inLibFacturasValidacionDatos.pas',
  inLibFacturasValidacionUniDAC in
    'src\DataModules\inLibFacturasValidacionUniDAC.pas',
  inLibFacturasCalculo in 'src\Lib\inLibFacturasCalculo.pas',
  inLibFacturasComposicion in 'src\Lib\inLibFacturasComposicion.pas',
  inLibFacturasBorrado in 'src\Lib\inLibFacturasBorrado.pas',
  inLibFacturasEfectos in 'src\Lib\inLibFacturasEfectos.pas',
  inLibDocumentoIntf in 'src\Lib\inLibDocumentoIntf.pas',
  inLibDocumento in 'src\Lib\inLibDocumento.pas',
  inLibFacturasCobrosPresentacion in
    'src\Lib\inLibFacturasCobrosPresentacion.pas',
  inLibFacturasEstadoFiscalPresentacion in
    'src\Lib\inLibFacturasEstadoFiscalPresentacion.pas',
  inLibFacturasOperacionFiscal in 'src\Lib\inLibFacturasOperacionFiscal.pas',
  inLibFacturasIncidenciaFiscalIntf in
    'src\Lib\inLibFacturasIncidenciaFiscalIntf.pas',
  inLibFacturasIncidenciaFiscal in 'src\Lib\inLibFacturasIncidenciaFiscal.pas',
  inLibFacturasRectificativaIntf in
    'src\Lib\inLibFacturasRectificativaIntf.pas',
  inLibFacturasRectificativa in 'src\Lib\inLibFacturasRectificativa.pas',
  inLibFacturasSubsanacionIntf in 'src\Lib\inLibFacturasSubsanacionIntf.pas',
  inLibFacturasSubsanacion in 'src\Lib\inLibFacturasSubsanacion.pas',
  inLibFacturasSubsanacionReglas in
    'src\Lib\inLibFacturasSubsanacionReglas.pas',
  inLibFacturasSubsanacionComparacion in
    'src\Lib\inLibFacturasSubsanacionComparacion.pas',
  inLibVerificacionNifIntf in 'src\Lib\inLibVerificacionNifIntf.pas',
  inLibMsgVerificacionNif in 'src\Lib\inLibMsgVerificacionNif.pas',
  inLibMsgSeguimientoErrores in 'src\Lib\inLibMsgSeguimientoErrores.pas',
  inLibVerificacionNif in 'src\Lib\inLibVerificacionNif.pas',
  inLibVerificacionNifAeat in 'src\Lib\inLibVerificacionNifAeat.pas',
  inLibVerificacionNifRoi in 'src\Lib\inLibVerificacionNifRoi.pas',
  inLibFacturasAplicacionIntf in 'src\Lib\inLibFacturasAplicacionIntf.pas',
  inLibFacturasAplicacion in 'src\Lib\inLibFacturasAplicacion.pas',
  inLibFacturasLineasEdicion in 'src\Lib\inLibFacturasLineasEdicion.pas',
  inLibFacturasConsolidacionPresentacion in
    'src\Lib\inLibFacturasConsolidacionPresentacion.pas',
  inLibFacturasColumnasPresentacion in
    'src\Lib\inLibFacturasColumnasPresentacion.pas',
  inLibFacturasMovimientos in 'src\Lib\inLibFacturasMovimientos.pas',
  inLibFacturasConsolidacion in 'src\Lib\inLibFacturasConsolidacion.pas',
  inLibFacturasReapertura in 'src\Lib\inLibFacturasReapertura.pas',
  inLibDevolucionesCompraStock in 'src\Lib\inLibDevolucionesCompraStock.pas',
  UniDataDevolucionesCompraStockRepositorio in
    'src\DataModules\UniDataDevolucionesCompraStockRepositorio.pas',
  inLibDevolucionesCompraPersistenciaIntf in
    'src\Lib\inLibDevolucionesCompraPersistenciaIntf.pas',
  UniDataDevolucionesCompraRepositorio in
    'src\DataModules\UniDataDevolucionesCompraRepositorio.pas',
  inLibFacturaPdfBlob in 'src\Lib\inLibFacturaPdfBlob.pas',
  inLibFormatoDocumento in 'src\Lib\inLibFormatoDocumento.pas',
  inLibInformesGuiasCache in 'src\Lib\inLibInformesGuiasCache.pas',
  inLibGridColumnChooser in 'src\Lib\inLibGridColumnChooser.pas',
  inLibConfigCampos in 'src\Lib\inLibConfigCampos.pas',
  inLibContextoSesionIntf in 'src\Lib\inLibContextoSesionIntf.pas',
  inLibContextoSesion in 'src\Lib\inLibContextoSesion.pas',
  inLibExcepcionesAplicacionIntf in
    'src\Lib\inLibExcepcionesAplicacionIntf.pas',
  inLibExcepcionesAplicacion in 'src\Lib\inLibExcepcionesAplicacion.pas',
  inLibEnvioErroresIntf in 'src\Lib\inLibEnvioErroresIntf.pas',
  inLibEnvioErrores in 'src\Lib\inLibEnvioErrores.pas',
  UniDataEnvioErroresEmpresaRepositorio in
    'src\DataModules\UniDataEnvioErroresEmpresaRepositorio.pas',
  UniDataErroresEnviosRepositorio in
    'src\DataModules\UniDataErroresEnviosRepositorio.pas',
  UniDataErroresEnvios in
    'src\DataModules\UniDataErroresEnvios.pas' {dmErroresEnvios: TDataModule},
  inLibFiltrosGuardadosIntf in 'src\Lib\inLibFiltrosGuardadosIntf.pas',
  inLibPerfilesUsuarioIntf in 'src\Lib\inLibPerfilesUsuarioIntf.pas',
  inLibPerfilesUsuarioValores in 'src\Lib\inLibPerfilesUsuarioValores.pas',
  inLibCatalogoSqlIntf in 'src\Lib\inLibCatalogoSqlIntf.pas',
  inLibCatalogoSqlValidacion in 'src\Lib\inLibCatalogoSqlValidacion.pas',
  inLibCatalogoSqlPerfiles in 'src\Lib\inLibCatalogoSqlPerfiles.pas',
  inLibCatalogoSqlAdmin in 'src\Lib\inLibCatalogoSqlAdmin.pas',
  inLibCatalogoSqlRegistro in 'src\Lib\inLibCatalogoSqlRegistro.pas',
  inLibCatalogoSqlIncidencias in 'src\Lib\inLibCatalogoSqlIncidencias.pas',
  inLibCatalogoSqlEjecucion in 'src\Lib\inLibCatalogoSqlEjecucion.pas',
  inLibTraduccionesIntf in 'src\Lib\inLibTraduccionesIntf.pas',
  inLibTraducciones in 'src\Lib\inLibTraducciones.pas',
  inLibTraduccionesInforme in 'src\Lib\inLibTraduccionesInforme.pas',
  inLibTraduccionesFastReport in 'src\Lib\inLibTraduccionesFastReport.pas',
  inLibParametrosIntf in 'src\Lib\inLibParametrosIntf.pas',
  inLibParametrosBase in 'src\Lib\inLibParametrosBase.pas',
  inLibConexionPerfilIntf in 'src\Lib\inLibConexionPerfilIntf.pas',
  inLibConexionPerfil in 'src\Lib\inLibConexionPerfil.pas',
  inLibDialectoSqlIntf in 'src\Lib\inLibDialectoSqlIntf.pas',
  inLibDialectosSql in 'src\Lib\inLibDialectosSql.pas',
  inLibPerfilAsistenteIA in 'src\Lib\inLibPerfilAsistenteIA.pas',
  inLibCredencialesConexionWindows in
    'src\Lib\inLibCredencialesConexionWindows.pas',
  inLibConexionPerfilIni in 'src\Lib\inLibConexionPerfilIni.pas',
  inLibApiSsh2 in 'src\3rdpartyComp\LibSSH2\inLibApiSsh2.pas',
  inLibTunelMySqlSsh in 'src\3rdpartyComp\LibSSH2\inLibTunelMySqlSsh.pas',
  inMtoModalTunelSsh in 'src\Modals\inMtoModalTunelSsh.pas' {frmModalTunelSsh},
  inLibConexionesIntf in 'src\Lib\inLibConexionesIntf.pas',
  inLibConexionesUniDAC in 'src\Lib\inLibConexionesUniDAC.pas',
  inLibErroresBBDD in 'src\Lib\inLibErroresBBDD.pas',
  inLibMsgColaTurno in 'src\Lib\inLibMsgColaTurno.pas',
  inLibColaTurnoIntf in 'src\Lib\inLibColaTurnoIntf.pas',
  UniDataColaTurno in 'src\DataModules\UniDataColaTurno.pas',
  inLibAuditoriaDatosIntf in 'src\Lib\inLibAuditoriaDatosIntf.pas',
  inLibAuditoriaDatos in 'src\Lib\inLibAuditoriaDatos.pas',
  inLibMonitorSQLIntf in 'src\Lib\inLibMonitorSQLIntf.pas',
  inLibMonitorSQLUniDAC in 'src\Lib\inLibMonitorSQLUniDAC.pas',
  inLibMonitorSQLLog in 'src\Lib\inLibMonitorSQLLog.pas',
  inLibPermisosIntf in 'src\Lib\inLibPermisosIntf.pas',
  inLibPermisos in 'src\Lib\inLibPermisos.pas',
  inLibPermisosUniDAC in 'src\Lib\inLibPermisosUniDAC.pas',
  inLibPermisosAdmin in 'src\Lib\inLibPermisosAdmin.pas',
  UniDataPermisosAdminRepositorio in
    'src\DataModules\UniDataPermisosAdminRepositorio.pas',
  inLibFiltroUsuario in 'src\Lib\inLibFiltroUsuario.pas',
  inLibGestorFiltrosMto in 'src\Lib\inLibGestorFiltrosMto.pas',
  inLibGestorPerfilesMto in 'src\Lib\inLibGestorPerfilesMto.pas',
  inLibGestorGuardianBorradoMto in 'src\Lib\inLibGestorGuardianBorradoMto.pas',
  inLibGestorGuiasGridMto in 'src\Lib\inLibGestorGuiasGridMto.pas',
  inLibMenuColumnasRejillaVcl in 'src\Lib\inLibMenuColumnasRejillaVcl.pas',
  inLibGestorTareasMto in 'src\Lib\inLibGestorTareasMto.pas',
  inLibGestorArticulosMto in 'src\Lib\inLibGestorArticulosMto.pas',
  inLibGestorCopiaLineasCompra in 'src\Lib\inLibGestorCopiaLineasCompra.pas',
  inLibLicenciaAplicacion in 'src\Lib\inLibLicenciaAplicacion.pas',
  inLibCambioArticuloColorIntf in 'src\Lib\inLibCambioArticuloColorIntf.pas',
  inLibCambioArticuloColor in 'src\Lib\inLibCambioArticuloColor.pas',
  inLibCambioArticuloColorHistoricoAmbito in
    'src\Lib\inLibCambioArticuloColorHistoricoAmbito.pas',
  inLibCambioArticuloColorHistoricoConsultaIntf in
    'src\Lib\inLibCambioArticuloColorHistoricoConsultaIntf.pas',
  UniDataCambioArticuloColorHistorico in
    'src\DataModules\UniDataCambioArticuloColorHistorico.pas',
  UniDataCambioArticuloColorHistoricoConsulta in
    'src\DataModules\UniDataCambioArticuloColorHistoricoConsulta.pas',
  UniDataMovimientosArticuloColor in
    'src\DataModules\UniDataMovimientosArticuloColor.pas',
  inLibMovimientosArticuloNavegacion in
    'src\Lib\inLibMovimientosArticuloNavegacion.pas',
  inMtoModalMovimientosArticuloColor in
                            'src\Modals\inMtoModalMovimientosArticuloColor.pas',
  UniDataCambioArticuloColorRepositorio in
                    'src\DataModules\UniDataCambioArticuloColorRepositorio.pas',
  inMtoFrmBase in 'src\Core\inMtoFrmBase.pas' {frmBase},
  inMtoLogon in 'src\Core\inMtoLogon.pas' {frmLogon},
  inMtoPrincipal in 'src\Core\inMtoPrincipal.pas' {frmMtoPrincipal},
  inMtoPrincipalAccionesVcl in 'src\Core\inMtoPrincipalAccionesVcl.pas',
  inMtoConsultoriaLlamadas in 'src\Forms\inMtoConsultoriaLlamadas.pas',
  inLibMsgScripter in 'src\Lib\inLibMsgScripter.pas',
  inLibMsgPaginasExtension in 'src\Lib\inLibMsgPaginasExtension.pas',
  inLibMenusScripter in 'src\Lib\inLibMenusScripter.pas',
  inLibColeccionesScripter in 'src\Lib\inLibColeccionesScripter.pas',
  inLibVariablesScripter in 'src\Lib\inLibVariablesScripter.pas',
  inLibEditorCodigoConsultoria in 'src\Lib\inLibEditorCodigoConsultoria.pas',
  inMtoIdiomasProyecto in 'src\Forms\inMtoIdiomasProyecto.pas',
  inLibLiteralesProyecto in 'src\Lib\inLibLiteralesProyecto.pas',
  inLibTextosProyecto in 'src\Lib\inLibTextosProyecto.pas',
  inLibEnlacesConsultoria in 'src\Lib\inLibEnlacesConsultoria.pas',
  inLibIdiomaConsultoria in 'src\Lib\inLibIdiomaConsultoria.pas',
  inLibAyudaConsultoria in 'src\Lib\inLibAyudaConsultoria.pas',
  inMtoLlamadasAccionesVcl in 'src\Forms\inMtoLlamadasAccionesVcl.pas',
  inMtoVistaLlamadas in 'src\Forms\inMtoVistaLlamadas.pas',
  UniDataPaginasExtension in 'src\DataModules\UniDataPaginasExtension.pas',
  inMtoPaginaExtension in 'src\Forms\inMtoPaginaExtension.pas',
  UniDataMtoConsultoria in 'src\DataModules\UniDataMtoConsultoria.pas',
  inLibFichaConsultoria in 'src\Lib\inLibFichaConsultoria.pas',
  inMtoModalArticulosPromocion in 'src\Modals\inMtoModalArticulosPromocion.pas',
  inMtoModalAsistentePromocion in 'src\Modals\inMtoModalAsistentePromocion.pas',
  inLibCarnetCliente in 'src\Lib\inLibCarnetCliente.pas',
  UniDataCarnetCliente in
                        'src\Caja\DataModules\Modelos\UniDataCarnetCliente.pas',
  inMtoModalCarnetCliente in 'src\Modals\inMtoModalCarnetCliente.pas',
  inLibPromocionConsultoria in 'src\Lib\inLibPromocionConsultoria.pas',
  UniDataPromocionConsultoriaTpv in
              'src\Caja\DataModules\Modelos\UniDataPromocionConsultoriaTpv.pas',
  inMtoSelectorConsultoria in 'src\Forms\inMtoSelectorConsultoria.pas',
  inMtoDetallesConsultoria in 'src\Forms\inMtoDetallesConsultoria.pas',
  inMtoEditorColumnasConsultoria in
                                 'src\Forms\inMtoEditorColumnasConsultoria.pas',
  inLibDisenoPantallaConsultoria in
                                   'src\Lib\inLibDisenoPantallaConsultoria.pas',
  inMtoConsultoriaMto in 'src\Forms\inMtoConsultoriaMto.pas',
  inMtoModalImpConsultoria in 'src\Modals\inMtoModalImpConsultoria.pas',
  inMtoDisenadorPaginas in 'src\Forms\inMtoDisenadorPaginas.pas',
  inMtoProyectoConsultoria in 'src\Forms\inMtoProyectoConsultoria.pas',
  UniDataLlamadasCliente in 'src\DataModules\UniDataLlamadasCliente.pas',
  inMtoPrincipalCertificadosVcl in 'src\Core\inMtoPrincipalCertificadosVcl.pas',
  inLibHuellaEsquemaIntf in 'src\Lib\inLibHuellaEsquemaIntf.pas',
  inLibHuellaEsquema in 'src\Lib\inLibHuellaEsquema.pas',
  inLibHuellaEsquemaRecurso in 'src\Lib\inLibHuellaEsquemaRecurso.pas',
  inLibMsgIntegridadEsquema in 'src\Lib\inLibMsgIntegridadEsquema.pas',
  inLibInformeIntegridadEsquema in 'src\Lib\inLibInformeIntegridadEsquema.pas',
  UniDataHuellaEsquema in 'src\DataModules\UniDataHuellaEsquema.pas',
  inMtoPrincipalIntegridadVcl in 'src\Core\inMtoPrincipalIntegridadVcl.pas',
  inMtoPrincipalPresentacionInicio in
                                'src\Core\inMtoPrincipalPresentacionInicio.pas',
  inMtoGen in 'src\Forms\inMtoGen.pas' {frmMtoGen},
  inMtoDocumento in 'src\Forms\inMtoDocumento.pas' {frmMtoDocumento},
  inMtoBusquedaDatos in 'src\Forms\inMtoBusquedaDatos.pas',
  inMtoFacturasIncidenciaFiscalVcl in
                               'src\Forms\inMtoFacturasIncidenciaFiscalVcl.pas',
  inMtoFacturasSubsanacionVcl in 'src\Forms\inMtoFacturasSubsanacionVcl.pas',
  inMtoVerificacionNifVcl in 'src\Forms\inMtoVerificacionNifVcl.pas',
  inMtoFacturasBase in 'src\Forms\inMtoFacturasBase.pas' {frmMtoFacturasBase},
  inMtoFacturasConsolidacionVcl in
                                  'src\Forms\inMtoFacturasConsolidacionVcl.pas',
  inMtoFacturasVistaVcl in 'src\Forms\inMtoFacturasVistaVcl.pas',
  inMtoFacturasCobrosVcl in 'src\Forms\inMtoFacturasCobrosVcl.pas',
  inMtoFacturasAccionesVcl in 'src\Forms\inMtoFacturasAccionesVcl.pas',
  inMtoFacturasNormal in 'src\Forms\inMtoFacturasNormal.pas',
  inMtoFacturasSimplif in 'src\Forms\inMtoFacturasSimplif.pas',
  inMtoArticulos in 'src\Forms\inMtoArticulos.pas' {frmMtoArticulos},
  inMtoArticulosGuardadoVcl in 'src\Forms\inMtoArticulosGuardadoVcl.pas',
  inMtoArticulosNavegacionFacturasVcl in
                            'src\Forms\inMtoArticulosNavegacionFacturasVcl.pas',
  inMtoArticulosStockVcl in 'src\Forms\inMtoArticulosStockVcl.pas',
  inMtoClientes in 'src\Forms\inMtoClientes.pas' {frmMtoClientes},
  inMtoContadores in 'src\Forms\inMtoContadores.pas' {frmMtoContadores},
  inMtoEmpresas in 'src\Forms\inMtoEmpresas.pas' {frmMtoEmpresas},
  inMtoFamilias in 'src\Forms\inMtoFamilias.pas' {frmMtoFamilias},
  inMtoFormasdePago in 'src\Forms\inMtoFormasdePago.pas' {frmMtoFormasdePago},
  inMtoGeneradorProcesos in 'src\Forms\inMtoGeneradorProcesos.pas',
  inMtoGenSearch in 'src\Forms\inMtoGenSearch.pas' {frmMtoSearch},
  inMtoEmpleados in 'src\Forms\inMtoEmpleados.pas' {frmMtoEmpleados},
  inMtoGrupos in 'src\Forms\inMtoGrupos.pas' {frmMtoGrupos},
  inMtoIvas in 'src\Forms\inMtoIvas.pas' {frmMtoIvas},
  inMtoIvasGrupos in 'src\Forms\inMtoIvasGrupos.pas' {frmMtoIvasGrupos},
  inMtoProveedores in 'src\Forms\inMtoProveedores.pas' {frmMtoProveedores},
  inMtoTarifas in 'src\Forms\inMtoTarifas.pas' {frmMtoTarifas},
  inLibTarifasPeriodicidad in 'src\Lib\inLibTarifasPeriodicidad.pas',
  UniDataTarifasPeriodicidadRepositorio in
    'src\DataModules\UniDataTarifasPeriodicidadRepositorio.pas',
  inMtoTarifasPeriodicidadVcl in 'src\Forms\inMtoTarifasPeriodicidadVcl.pas',
  inLibTarifasDescuentoCondicionesPersistenciaIntf in
                 'src\Lib\inLibTarifasDescuentoCondicionesPersistenciaIntf.pas',
  inMtoUsuarios in 'src\Forms\inMtoUsuarios.pas' {frmMtoUsuarios},
  inMtoUsuariosPerfiles in 'src\Forms\inMtoUsuariosPerfiles.pas',
  inMtoPermisos in 'src\Forms\inMtoPermisos.pas' {frmMtoPermisos},
  inMtoPermisosArbol in 'src\Forms\inMtoPermisosArbol.pas',
  inMtoModalArtTar in 'src\Modals\inMtoModalArtTar.pas' {frmMtoModalArtTar},
  inMtoModalFacRec in 'src\Modals\inMtoModalFacRec.pas' {frmGenFacRec},
  inMtoModalResolverIncidenciaVerifactu in
                         'src\Modals\inMtoModalResolverIncidenciaVerifactu.pas',
  inMtoModalGenFilter in 'src\Modals\inMtoModalGenFilter.pas',
  inMtoModalGenImp in 'src\Modals\inMtoModalGenImp.pas' {frmPrint},
  inMtoModalGenImpEle in 'src\Modals\inMtoModalGenImpEle.pas' {frmMtoModalGenImpEle},
  inMtoModalGenImpSave in 'src\Modals\inMtoModalGenImpSave.pas' {frmModalGenImpSave},
  inMtoModalGuardarFiltro in 'src\Modals\inMtoModalGuardarFiltro.pas' {frmModalGuardarFiltro},
  inMtoModalGestionFiltros in 'src\Modals\inMtoModalGestionFiltros.pas' {frmModalGestionFiltros},
  inMtoModalGuiasBase in 'src\Modals\inMtoModalGuiasBase.pas' {frmModalGuiasBase},
  inMtoModalInformesGuias in 'src\Modals\inMtoModalInformesGuias.pas' {frmModalInformesGuias},
  inMtoModalGridGuias in 'src\Modals\inMtoModalGridGuias.pas' {frmModalGridGuias},
  inMtoModalWizardEditar in 'src\Modals\inMtoModalWizardEditar.pas' {frmModalWizardEditar},
  inMtoModalGenPass in 'src\Modals\inMtoModalGenPass.pas' {frmModalGenPass},
  inMtoModalContrasenaCopia in 'src\Modals\inMtoModalContrasenaCopia.pas',
  inMtoModalBloqueoSesion in 'src\Modals\inMtoModalBloqueoSesion.pas',
  inMtoModalErrorAplicacion in 'src\Modals\inMtoModalErrorAplicacion.pas',
  inMtoModalProcesosAuxiliaresBBDD in 'src\Modals\inMtoModalProcesosAuxiliaresBBDD.pas' {frmModalProcesosAuxiliaresBBDD},
  inMtoModalCambioArticuloColor in 'src\Modals\inMtoModalCambioArticuloColor.pas' {frmModalCambioArticuloColor},
  inMtoModalCambioArticuloColorHistorico in 'src\Modals\inMtoModalCambioArticuloColorHistorico.pas' {frmModalHistoricoArtColor},
  inMtoModalMensajeTexto in 'src\Modals\inMtoModalMensajeTexto.pas',
  inMtoErroresEnvios in 'src\Forms\inMtoErroresEnvios.pas' {frmMtoErroresEnvios},
  inLibSeguimientoErrores in 'src\Lib\inLibSeguimientoErrores.pas',
  inLibActualizacionSoporte in 'src\Lib\inLibActualizacionSoporte.pas',
  inLibActualizacionVersion in 'src\Lib\inLibActualizacionVersion.pas',
  inLibActualizacionIntf in 'src\Lib\inLibActualizacionIntf.pas',
  inLibActualizacionInstalacion in 'src\Lib\inLibActualizacionInstalacion.pas',
  inLibActualizacionEstado in 'src\Lib\inLibActualizacionEstado.pas',
  inLibActualizacionScriptsLectura in 'src\Lib\inLibActualizacionScriptsLectura.pas',
  inLibActualizacionPrecedencia in 'src\Lib\inLibActualizacionPrecedencia.pas',
  inLibActualizacionComparacion in 'src\Lib\inLibActualizacionComparacion.pas',
  inLibMotorBaseDatos in 'src\Lib\inLibMotorBaseDatos.pas',
  inLibFirmaEjecutable in 'src\Lib\inLibFirmaEjecutable.pas',
  inLibFirmaEjecutableVcl in 'src\Lib\inLibFirmaEjecutableVcl.pas',
  UniDataVersionServidor in 'src\DataModules\UniDataVersionServidor.pas',
  inLibActualizacionScripts in 'src\Lib\inLibActualizacionScripts.pas',
  inLibActualizacionServicio in 'src\Lib\inLibActualizacionServicio.pas',
  inLibActualizacionProceso in 'src\Lib\inLibActualizacionProceso.pas',
  inMtoModalActualizacion in 'src\Modals\inMtoModalActualizacion.pas' {frmModalActualizacion},
  inLibMsgServiciosOffLine in 'src\Lib\inLibMsgServiciosOffLine.pas',
  inLibServiciosOffLineIntf in 'src\Lib\inLibServiciosOffLineIntf.pas',
  inLibServiciosOffLine in 'src\Lib\inLibServiciosOffLine.pas',
  inLibProgramadorTareasWindows in 'src\Lib\inLibProgramadorTareasWindows.pas',
  inLibServiciosOffLineElevacion in 'src\Lib\inLibServiciosOffLineElevacion.pas',
  inMtoModalServiciosOffLine in 'src\Modals\inMtoModalServiciosOffLine.pas' {frmModalServiciosOffLine},
  inMtoModalListadoVentas in 'src\Modals\inMtoModalListadoVentas.pas' {frmModalListadoVentas},
  inMtoModalImpFac in 'src\Modals\inMtoModalImpFac.pas' {frmPrintFac},
  inMtoModalImpRecFac in 'src\Modals\inMtoModalImpRecFac.pas' {frmPrintRecFac},
  inMtoModalImpSesion in 'src\Modals\inMtoModalImpSesion.pas' {frmPrintSesion},
  inMtoModalImpFacCompra in 'src\Modals\inMtoModalImpFacCompra.pas' {frmPrintFacCompra},
  inMtoModalImpFacCompraV in 'src\Modals\inMtoModalImpFacCompraV.pas' {frmPrintFacCompraV},
  inMtoModalImpAlbCompra in 'src\Modals\inMtoModalImpAlbCompra.pas' {frmPrintAlbCompra},
  inMtoModalImpAlbCompraV in 'src\Modals\inMtoModalImpAlbCompraV.pas' {frmPrintAlbCompraV},
  inMtoModalEtiqAlb in 'src\Modals\inMtoModalEtiqAlb.pas' {frmPrintEtiqArt: TfrmPrintEtiqAlb},
  inMtoModalEtiqPed in 'src\Modals\inMtoModalEtiqPed.pas' {frmPrintEtiqArt: TfrmPrintEtiqPed},
  inMtoModalImpDevCompra in 'src\Modals\inMtoModalImpDevCompra.pas' {frmPrintDevCompra},
  inMtoModalImpDevCompraV in 'src\Modals\inMtoModalImpDevCompraV.pas' {frmPrintDevCompraV},
  inMtoModalEtiqDev in 'src\Modals\inMtoModalEtiqDev.pas' {frmPrintEtiqArt: TfrmPrintEtiqDev},
  inMtoModalDistribuidor in 'src\Modals\inMtoModalDistribuidor.pas' {frmModalDistribuidor},
  inMtoModalDocsCreados in 'src\Modals\inMtoModalDocsCreados.pas' {frmModalDocsCreados},
  inMtoModalCliEti in 'src\Modals\inMtoModalCliEti.pas' {frmPrintCliEti},
  inMtoModalEtiqArt in 'src\Modals\inMtoModalEtiqArt.pas' {frmPrintEtiqArt},
  inMtoModalImpMultiFiltro in 'src\Modals\inMtoModalImpMultiFiltro.pas' {frmPrintMultiFiltro},
  inMtoModalImpBalanceTallas in 'src\Modals\inMtoModalImpBalanceTallas.pas' {frmPrintBalanceTallas},
  inMtoModalImpBalanceSinTallas in 'src\Modals\inMtoModalImpBalanceSinTallas.pas' {frmPrintBalanceSinTallas},
  inMtoModalImpMovVentasArt in 'src\Modals\inMtoModalImpMovVentasArt.pas' {frmPrintMovVentasArt},
  inMtoModalImpComparativaVentas in 'src\Modals\inMtoModalImpComparativaVentas.pas' {frmPrintComparativaVentas},
  inLibComparativaVentasIntf in 'src\Lib\inLibComparativaVentasIntf.pas',
  inLibComparativaVentas in 'src\Lib\inLibComparativaVentas.pas',
  inLibComparativaVentasInforme in 'src\Lib\inLibComparativaVentasInforme.pas',
  inLibInformeTabular in 'src\Lib\inLibInformeTabular.pas',
  inLibInformeTabularExcel in 'src\Lib\inLibInformeTabularExcel.pas',
  inLibPersonalizarExcel in 'src\Lib\inLibPersonalizarExcel.pas',
  inMtoPersonalizarExcel in 'src\Core\inMtoPersonalizarExcel.pas',
  inLibMsgInformesCliente in 'src\Lib\inLibMsgInformesCliente.pas',
  inLibBalanceResumenInforme in 'src\Lib\inLibBalanceResumenInforme.pas',
  UniDataBalanceComplementos in
    'src\DataModules\UniDataBalanceComplementos.pas',
  UniDataFiltroProveedorLoteSql in
    'src\DataModules\UniDataFiltroProveedorLoteSql.pas',
  UniDataBalanceComplementosSql in
    'src\DataModules\UniDataBalanceComplementosSql.pas',
  UniDataComparativaVentasRepositorio in 'src\DataModules\UniDataComparativaVentasRepositorio.pas',
  inMtoModalImpDocsProveedor in 'src\Modals\inMtoModalImpDocsProveedor.pas' {frmPrintDocsProveedor},
  inMtoModalImpLibrosIva in 'src\Modals\inMtoModalImpLibrosIva.pas' {frmPrintLibrosIva},
  inMtoModalImpEfectosPago in 'src\Modals\inMtoModalImpEfectosPago.pas' {frmPrintEfectosPago},
  inMtoSplash in 'src\Core\inMtoSplash.pas' {frmSplash},
  UniDataConexionFabrica in 'src\DataModules\UniDataConexionFabrica.pas',
  UniDataReconexionAcotada in 'src\DataModules\UniDataReconexionAcotada.pas',
  UniDataConn in 'src\DataModules\UniDataConn.pas' {dmConn: TDataModule},
  UniDataComposicionAplicacion in 'src\DataModules\UniDataComposicionAplicacion.pas',
  UniDataComposicionAplicacionProcesosSegundoPlano in 'src\DataModules\UniDataComposicionAplicacionProcesosSegundoPlano.pas',
  inMtoMantenimientosInyeccionRaiz in 'src\Core\inMtoMantenimientosInyeccionRaiz.pas',
  inMtoCajaInyeccionRaiz in 'src\Core\inMtoCajaInyeccionRaiz.pas',
  inMtoConfiguracionInyeccionRaiz in 'src\Core\inMtoConfiguracionInyeccionRaiz.pas',
  UniDataFacturasInyeccion in 'src\DataModules\UniDataFacturasInyeccion.pas',
  UniDataInventariosInyeccion in 'src\DataModules\UniDataInventariosInyeccion.pas',
  UniDataRepositoriosPantalla in 'src\DataModules\UniDataRepositoriosPantalla.pas',
  UniDataRepositoriosGeneralesPantalla in 'src\DataModules\UniDataRepositoriosGeneralesPantalla.pas',
  UniDataRepositoriosCajaPantalla in 'src\DataModules\UniDataRepositoriosCajaPantalla.pas',
  UniDataCajaPantallaComposicion in 'src\DataModules\UniDataCajaPantallaComposicion.pas',
  inLibArticulosInyeccion in 'src\Lib\inLibArticulosInyeccion.pas',
  inLibCajaPantallaInyeccion in 'src\Lib\inLibCajaPantallaInyeccion.pas',
  inLibComprasSesionesInyeccion in 'src\Lib\inLibComprasSesionesInyeccion.pas',
  inLibFacturasInyeccion in 'src\Lib\inLibFacturasInyeccion.pas',
  inLibInventariosInyeccion in 'src\Lib\inLibInventariosInyeccion.pas',
  inLibVentasPantallaInyeccion in 'src\Lib\inLibVentasPantallaInyeccion.pas',
  UniDataCajaPantallaHistoricos in 'src\DataModules\UniDataCajaPantallaHistoricos.pas',
  UniDataComprasPantallaComposicion in 'src\DataModules\UniDataComprasPantallaComposicion.pas',
  UniDataComprasPantallaPersistencia in 'src\DataModules\UniDataComprasPantallaPersistencia.pas',
  UniDataConfiguracionPantalla in 'src\DataModules\UniDataConfiguracionPantalla.pas',
  UniDataRepositoriosArticulosPantalla in 'src\DataModules\UniDataRepositoriosArticulosPantalla.pas',
  UniDataRepositoriosConfiguracionAplicacionPantalla in 'src\DataModules\UniDataRepositoriosConfiguracionAplicacionPantalla.pas',
  UniDataRepositoriosConfiguracionPantalla in 'src\DataModules\UniDataRepositoriosConfiguracionPantalla.pas',
  UniDataRepositoriosDocumentosPantalla in 'src\DataModules\UniDataRepositoriosDocumentosPantalla.pas',
  UniDataRepositoriosOperacionesAplicacionPantalla in 'src\DataModules\UniDataRepositoriosOperacionesAplicacionPantalla.pas',
  UniDataRepositoriosOperacionesPantalla in 'src\DataModules\UniDataRepositoriosOperacionesPantalla.pas',
  UniDataRepositoriosRemesasPantalla in 'src\DataModules\UniDataRepositoriosRemesasPantalla.pas',
  UniDataRepositoriosTicketsCajaPantalla in 'src\DataModules\UniDataRepositoriosTicketsCajaPantalla.pas',
  UniDataRepositoriosVentasPantalla in 'src\DataModules\UniDataRepositoriosVentasPantalla.pas',
  UniDataVentasPantallaComposicion in 'src\DataModules\UniDataVentasPantallaComposicion.pas',
  UniDataVentasPantallaFacturasSimplificadas in 'src\DataModules\UniDataVentasPantallaFacturasSimplificadas.pas',
  UniDataVentasPantallaPedidos in 'src\DataModules\UniDataVentasPantallaPedidos.pas',
  inLibCajaPantallaDetalleHistorico in 'src\Lib\inLibCajaPantallaDetalleHistorico.pas',
  inLibCajaPantallaHistoricos in 'src\Lib\inLibCajaPantallaHistoricos.pas',
  inLibCajaPantallaHistoricosIntf in 'src\Lib\inLibCajaPantallaHistoricosIntf.pas',
  inLibComprasPantallaArticuloDevolucion in 'src\Lib\inLibComprasPantallaArticuloDevolucion.pas',
  inLibComprasPantallaIntf in 'src\Lib\inLibComprasPantallaIntf.pas',
  inLibComprasPantallaTransaccion in 'src\Lib\inLibComprasPantallaTransaccion.pas',
  inLibVentasPantallaCrearAlbaran in 'src\Lib\inLibVentasPantallaCrearAlbaran.pas',
  inLibVentasPantallaIntf in 'src\Lib\inLibVentasPantallaIntf.pas',
  UniDataGeneradorProcesosRepositorio in 'src\DataModules\UniDataGeneradorProcesosRepositorio.pas',
  inLibPlanEjecucionMariaDB in 'src\Lib\inLibPlanEjecucionMariaDB.pas',
  UniDataMetadatosBBDDRepositorio in 'src\DataModules\UniDataMetadatosBBDDRepositorio.pas',
  UniDataInformeBalanceSinTallasRepositorio in 'src\DataModules\UniDataInformeBalanceSinTallasRepositorio.pas',
  UniDataInformeBalanceTallasRepositorio in 'src\DataModules\UniDataInformeBalanceTallasRepositorio.pas',
  UniDataBalanceUnidades in 'src\DataModules\UniDataBalanceUnidades.pas',
  UniDataInformeDocumentosProveedorRepositorio in 'src\DataModules\UniDataInformeDocumentosProveedorRepositorio.pas',
  UniDataInformeLibrosIvaRepositorio in 'src\DataModules\UniDataInformeLibrosIvaRepositorio.pas',
  UniDataLibrosIvaSql in 'src\DataModules\UniDataLibrosIvaSql.pas',
  UniDataInformeEfectosPagoRepositorio in 'src\DataModules\UniDataInformeEfectosPagoRepositorio.pas',
  UniDataInformeFacturaRepositorio in 'src\DataModules\UniDataInformeFacturaRepositorio.pas',
  UniDataInformeMovimientosVentasArticuloRepositorio in 'src\DataModules\UniDataInformeMovimientosVentasArticuloRepositorio.pas',
  UniDataInformeMultiFiltroRepositorio in 'src\DataModules\UniDataInformeMultiFiltroRepositorio.pas',
  UniDataInformeRecibosFacturaRepositorio in 'src\DataModules\UniDataInformeRecibosFacturaRepositorio.pas',
  UniDataInformeVerifactuDeclaracionRepositorio in 'src\DataModules\UniDataInformeVerifactuDeclaracionRepositorio.pas',
  UniDataLogonRepositorio in 'src\DataModules\UniDataLogonRepositorio.pas',
  UniDataMovimientosAlmacenRepositorio in 'src\DataModules\UniDataMovimientosAlmacenRepositorio.pas',
  UniDataMovimientosAlmacenRecalculo in 'src\DataModules\UniDataMovimientosAlmacenRecalculo.pas',
  UniDataWizardEditarRepositorio in 'src\DataModules\UniDataWizardEditarRepositorio.pas',
  inLibGeneradorProcesosAplicacion in 'src\Lib\inLibGeneradorProcesosAplicacion.pas',
  inLibProteccionDatosFacturacion in 'src\Lib\inLibProteccionDatosFacturacion.pas',
  inLibMetadatosBBDDIntf in 'src\Lib\inLibMetadatosBBDDIntf.pas',
  inLibInformeBalanceSinTallasPersistenciaIntf in 'src\Lib\inLibInformeBalanceSinTallasPersistenciaIntf.pas',
  inLibInformeBalanceTallasPersistenciaIntf in 'src\Lib\inLibInformeBalanceTallasPersistenciaIntf.pas',
  inLibInformeDocumentosProveedorPersistenciaIntf in 'src\Lib\inLibInformeDocumentosProveedorPersistenciaIntf.pas',
  inLibInformeLibrosIvaPersistenciaIntf in 'src\Lib\inLibInformeLibrosIvaPersistenciaIntf.pas',
  inLibLibrosIva in 'src\Lib\inLibLibrosIva.pas',
  inLibLibrosIvaExcel in 'src\Lib\inLibLibrosIvaExcel.pas',
  inLibInformeEfectosPagoPersistenciaIntf in 'src\Lib\inLibInformeEfectosPagoPersistenciaIntf.pas',
  inLibInformeFacturaPersistenciaIntf in 'src\Lib\inLibInformeFacturaPersistenciaIntf.pas',
  inLibInformeMovimientosVentasArticuloPersistenciaIntf in 'src\Lib\inLibInformeMovimientosVentasArticuloPersistenciaIntf.pas',
  inLibInformeMultiFiltroPersistenciaIntf in 'src\Lib\inLibInformeMultiFiltroPersistenciaIntf.pas',
  inLibInformeRecibosFacturaPersistenciaIntf in 'src\Lib\inLibInformeRecibosFacturaPersistenciaIntf.pas',
  inLibInformeVerifactuDeclaracionPersistenciaIntf in 'src\Lib\inLibInformeVerifactuDeclaracionPersistenciaIntf.pas',
  inLibLogonAplicacion in 'src\Lib\inLibLogonAplicacion.pas',
  inLibLogonAplicacionIntf in 'src\Lib\inLibLogonAplicacionIntf.pas',
  inLibArranqueAplicacion in 'src\Lib\inLibArranqueAplicacion.pas',
  inLibMovimientosAlmacenAplicacion in 'src\Lib\inLibMovimientosAlmacenAplicacion.pas',
  inLibMtoGenAplicacion in 'src\Lib\inLibMtoGenAplicacion.pas',
  inLibMtoGenAplicacionIntf in 'src\Lib\inLibMtoGenAplicacionIntf.pas',
  inLibWizardEditarPersistenciaIntf in 'src\Lib\inLibWizardEditarPersistenciaIntf.pas',
  UniDataGen in 'src\DataModules\UniDataGen.pas' {dmBase: TDataModule},
  UniDataAperturaConsultas in 'src\DataModules\UniDataAperturaConsultas.pas',
  UniDataArticulos in 'src\DataModules\UniDataArticulos.pas' {dmArticulos: TdmArticulos},
  UniDataClientes in 'src\DataModules\UniDataClientes.pas' {dmClientes: TdmClientes},
  UniDataContadores in 'src\DataModules\UniDataContadores.pas' {dmContadores: dmContadores},
  UniDataEmpresas in 'src\DataModules\UniDataEmpresas.pas' {dmEmpresas: TdmEmpresas},
  UniDataFamilias in 'src\DataModules\UniDataFamilias.pas' {dmFamilias1. TdmFamilias},
  UniDataFormasdePago in 'src\DataModules\UniDataFormasdePago.pas' {dmFormasdePago: TdmFormasdePago},
  UniDataGeneradorProcesos in 'src\DataModules\UniDataGeneradorProcesos.pas' {dmGeneradorProcesos: TDataModule},
  UniDataMetadatosBBDD in 'src\DataModules\UniDataMetadatosBBDD.pas' {dmMetadatosBBDD: TdmMetadatosBBDD},
  UniDataEmpleados in 'src\DataModules\UniDataEmpleados.pas' {dmEmpleados: TDataModule},
  UniDataGrupos in 'src\DataModules\UniDataGrupos.pas' {dmGrupos: TDataModule},
  UniDataIvas in 'src\DataModules\UniDataIvas.pas' {dmIvas: TDataModule},
  UniDataIvasGrupos in 'src\DataModules\UniDataIvasGrupos.pas' {dmIvasGrupos: TDataModule},
  UniDataPerfiles in 'src\DataModules\UniDataPerfiles.pas' {dmPerfiles: TDataModule},
  UniDataFiltros in 'src\DataModules\UniDataFiltros.pas' {dmFiltros: TDataModule},
  UniDataProveedores in 'src\DataModules\UniDataProveedores.pas' {dmProveedores: TDataModule},
  UniDataTarifas in 'src\DataModules\UniDataTarifas.pas' {dmTarifas: TDataModule},
  UniDataTarifasDescuentoCondicionesRepositorio in 'src\DataModules\UniDataTarifasDescuentoCondicionesRepositorio.pas',
  UniDataUsuarios in 'src\DataModules\UniDataUsuarios.pas' {dmUsuarios: TDataModule},
  UniDataUsuariosPerfiles in 'src\DataModules\UniDataUsuariosPerfiles.pas' {dmUsuariosPerfiles: TDataModule},
  UniDataPermisosGrupo in 'src\DataModules\UniDataPermisosGrupo.pas' {dmPermisosGrupo: TDataModule},
  UniDataFacturas in 'src\DataModules\UniDataFacturas.pas' {dmFacturas: TdmFacturas},
  UniDataComandoImprimirFacturasConsulta in 'src\DataModules\UniDataComandoImprimirFacturasConsulta.pas',
  UniDataFacturasConfiguracion in 'src\DataModules\UniDataFacturasConfiguracion.pas',
  UniDataFacturasIncidenciaFiscal in 'src\DataModules\UniDataFacturasIncidenciaFiscal.pas',
  UniDataFacturasRectificativa in 'src\DataModules\UniDataFacturasRectificativa.pas',
  UniDataFacturasSubsanacion in 'src\DataModules\UniDataFacturasSubsanacion.pas',
  UniDataGenFilter in 'src\DataModules\UniDataGenFilter.pas' {dmGenFilter: TDataModule},
  inMtoPedidos in 'src\Forms\inMtoPedidos.pas' {frmMtoPedidos},
  UniDataPedidos in 'src\DataModules\UniDataPedidos.pas' {/cxButtonHelper in 'cxButtonHelper.pas';: TdmPedidos},
  inLibPedidosVentaPresentacionReglas in 'src\Lib\inLibPedidosVentaPresentacionReglas.pas',
  UniDataPedidosVentaFlujoEdicion in 'src\DataModules\UniDataPedidosVentaFlujoEdicion.pas',
  UniDataPedidosPrestaShopEscrituras in 'src\DataModules\UniDataPedidosPrestaShopEscrituras.pas',
  inMtoPaises in 'src\Forms\inMtoPaises.pas' {frmMtoPaises},
  UniDataPaises in 'src\DataModules\UniDataPaises.pas' {dmPaises: TDataModule},
  inMtoUnidadesMedida in 'src\Forms\inMtoUnidadesMedida.pas' {frmMtoUnidadesMedida},
  UniDataUnidadesMedida in 'src\DataModules\UniDataUnidadesMedida.pas' {dmUnidadesMedida: TDataModule},
  inLibCertificates in 'src\Lib\inLibCertificates.pas',
  inMtoModalEmpCer in 'src\Modals\inMtoModalEmpCer.pas',
  inMtoModalSeriesDocumentos in 'src\Modals\inMtoModalSeriesDocumentos.pas' {frmModalSeriesDocumentos},
  UniDataSeriesDocumentosRepositorio in 'src\DataModules\UniDataSeriesDocumentosRepositorio.pas',
  inMtoCajaMenu in 'src\Caja\Forms\Configuracion\inMtoCajaMenu.pas' {frmMtoMenuCaja},
  inMtoCajaOpe in 'src\Caja\Forms\Ventas\inMtoCajaOpe.pas' {frmMtoOpeCaja},
  inMtoCajaEditorLineasDecisiones in 'src\Caja\Forms\Ventas\inMtoCajaEditorLineasDecisiones.pas',
  inMtoCajaEditorLineasInteraccion in 'src\Caja\Forms\Ventas\inMtoCajaEditorLineasInteraccion.pas',
  inMtoCajaEditorLineasBusqueda in 'src\Caja\Forms\Ventas\inMtoCajaEditorLineasBusqueda.pas',
  inMtoCajaEditorLineasRender in 'src\Caja\Forms\Ventas\inMtoCajaEditorLineasRender.pas',
  inMtoCajaCierreVentaVcl in 'src\Caja\Forms\Ventas\inMtoCajaCierreVentaVcl.pas',
  inMtoCajaEntradaVcl in 'src\Caja\Forms\Ventas\inMtoCajaEntradaVcl.pas',
  inMtoCajaImpresorVenta in 'src\Caja\Forms\Ventas\inMtoCajaImpresorVenta.pas',
  UniDataCaja in 'src\Caja\DataModules\Ventas\UniDataCaja.pas' {dmCajaOpe},
  UniDataCajaCierreVenta in 'src\Caja\DataModules\Ventas\UniDataCajaCierreVenta.pas',
  UniDataCajaUnidadTrabajo in 'src\Caja\DataModules\Ventas\UniDataCajaUnidadTrabajo.pas',
  inMtoCajaOperacionVclInyeccion in 'src\Caja\Forms\Ventas\inMtoCajaOperacionVclInyeccion.pas',
  inMtoTraspasoOpe in 'src\Caja\Forms\Traspasos\inMtoTraspasoOpe.pas' {frmMtoOpeTraspaso},
  inMtoTraspasoSolicitudesHist in 'src\Caja\Forms\Traspasos\inMtoTraspasoSolicitudesHist.pas' {frmMtoTraspasoSolicitudesHist},
  inLibTraspasoOpePersistenciaIntf in 'src\Caja\Lib\Contratos\inLibTraspasoOpePersistenciaIntf.pas',
  UniDataTraspasoOpeRepositorio in 'src\Caja\DataModules\Traspasos\UniDataTraspasoOpeRepositorio.pas',
  UniDataTraspaso in 'src\Caja\DataModules\Traspasos\UniDataTraspaso.pas' {dmTraspaso: TDataModule},
  UniDataTraspasoSolicitudesHist in 'src\Caja\DataModules\Traspasos\UniDataTraspasoSolicitudesHist.pas' {dmTraspasoSolicitudesHist: TdmTraspasoSolicitudesHist},
  inLibTraspasoTicketIntf in 'src\Caja\Lib\Contratos\inLibTraspasoTicketIntf.pas',
  UniDataTraspasoTicketRepositorio in 'src\Caja\DataModules\Traspasos\UniDataTraspasoTicketRepositorio.pas',
  inLibTraspasoTicket in 'src\Caja\Lib\Traspasos\inLibTraspasoTicket.pas',
  inLibTransitoEmpresas in 'src\Caja\Lib\Traspasos\inLibTransitoEmpresas.pas',
  inLibTraspasoSolicitudAtencion in 'src\Caja\Lib\Traspasos\inLibTraspasoSolicitudAtencion.pas',
  inLibTraspasoSolicitudesExcel in 'src\Caja\Lib\Traspasos\inLibTraspasoSolicitudesExcel.pas',
  inLibOperacionesCajaExcel in 'src\Caja\Lib\Ventas\inLibOperacionesCajaExcel.pas',
  inLibGridArticulos in 'src\Lib\inLibGridArticulos.pas',
  inLibColumnasSkuIntf in 'src\Lib\inLibColumnasSkuIntf.pas',
  inLibLineaSku in 'src\Lib\inLibLineaSku.pas',
  inLibColumnasSku in 'src\Lib\inLibColumnasSku.pas',
  inLibColumnasSkuModoSku in 'src\Lib\inLibColumnasSkuModoSku.pas',
  inLibColumnasSkuModoDesglose in 'src\Lib\inLibColumnasSkuModoDesglose.pas',
  inLibModoTallasIntf in 'src\Lib\inLibModoTallasIntf.pas',
  inLibDistribuidorTallas in 'src\Lib\inLibDistribuidorTallas.pas',
  inLibModoTallasModelo in 'src\Lib\inLibModoTallasModelo.pas',
  inLibModoTallasLineas in 'src\Lib\inLibModoTallasLineas.pas',
  inLibModoTallasConversion in 'src\Lib\inLibModoTallasConversion.pas',
  inLibModoTallasBuscador in 'src\Lib\inLibModoTallasBuscador.pas',
  inLibModoTallasPresentacion in 'src\Lib\inLibModoTallasPresentacion.pas',
  UniDataModoTallas in 'src\DataModules\UniDataModoTallas.pas',
  UniDataColumnasSkuServicios in 'src\DataModules\UniDataColumnasSkuServicios.pas',
  inLibColumnasSkuModoTallas in 'src\Lib\inLibColumnasSkuModoTallas.pas',
  inLibLectorScanner in 'src\Lib\inLibLectorScanner.pas',
  inLibLectorDocumento in 'src\Lib\inLibLectorDocumento.pas',
  inMtoCajaFaseCobro in 'src\Caja\Forms\Cobros\inMtoCajaFaseCobro.pas' {frmMtoCajaFaseCobro},
  inMtoCajaFormasPago in 'src\Caja\Forms\Configuracion\inMtoCajaFormasPago.pas' {frmMtoCajaFormasPago},
  UniDataCajaFormasPago in 'src\Caja\DataModules\Configuracion\UniDataCajaFormasPago.pas' {dmCajaFormasPago: TdmCajaFormasPago},
  inLibGenBusq in 'src\Lib\inLibGenBusq.pas',
  inLibPreviewExcel in 'src\Lib\inLibPreviewExcel.pas',
  inMtoAlmacenes in 'src\Forms\inMtoAlmacenes.pas' {frmMtoAlmacenes},
  UniDataAlmacenes in 'src\DataModules\UniDataAlmacenes.pas' {dmAlmacenes: TDataModule},
  inMtoModalCajDef in 'src\Modals\inMtoModalCajDef.pas' {frmMtoModalCajDef},
  inLibCajasDefectoPersistenciaIntf in 'src\Lib\inLibCajasDefectoPersistenciaIntf.pas',
  UniDataCajasDefectoRepositorio in 'src\DataModules\UniDataCajasDefectoRepositorio.pas',
  UniDataDatosProveedorDocumento in 'src\DataModules\UniDataDatosProveedorDocumento.pas',
  inLibFormManager in 'src\Lib\inLibFormManager.pas',
  inLibVentanaSeparadaVcl in 'src\Lib\inLibVentanaSeparadaVcl.pas',
  inLibArrastrePestanasVcl in 'src\Lib\inLibArrastrePestanasVcl.pas',
  inMtoPreviewExcel in 'src\Core\inMtoPreviewExcel.pas' {frmMtoPreviewExcel},
  inLibDevExcel in 'src\Lib\inLibDevExcel.pas',
  inLibdxSpreadSheetStrs_ESP in 'src\Lib\inLibdxSpreadSheetStrs_ESP.pas',
  inMtoCajaReferenciaPago in 'src\Caja\Forms\Cobros\inMtoCajaReferenciaPago.pas' {frmCajaReferenciaPago},
  inLibFaseCobro in 'src\Caja\Lib\Cobros\inLibFaseCobro.pas',
  inLibFaseCobroCalculo in 'src\Caja\Lib\Cobros\inLibFaseCobroCalculo.pas',
  inLibFaseCobroPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibFaseCobroPersistenciaIntf.pas',
  UniDataFaseCobroRepositorio in 'src\Caja\DataModules\Cobros\UniDataFaseCobroRepositorio.pas',
  inLibCajaVentanasIntf in 'src\Caja\Lib\Contratos\inLibCajaVentanasIntf.pas',
  inLibCajaDatosFactura in 'src\Caja\Lib\Ventas\inLibCajaDatosFactura.pas',
  inLibCajaTipos in 'src\Caja\Lib\Ventas\inLibCajaTipos.pas',
  inLibCajaVentaIntf in 'src\Caja\Lib\Contratos\inLibCajaVentaIntf.pas',
  inLibCajaVentaCliente in 'src\Caja\Lib\Ventas\inLibCajaVentaCliente.pas',
  inLibSimulacionPrecioCaja in 'src\Caja\Lib\Ventas\inLibSimulacionPrecioCaja.pas',
  inLibPrecioLineaVenta in 'src\Lib\inLibPrecioLineaVenta.pas',
  inLibCajaVentaOperacion in 'src\Caja\Lib\Ventas\inLibCajaVentaOperacion.pas',
  inLibCajaStock in 'src\Caja\Lib\Ventas\inLibCajaStock.pas',
  inLibCajaStockLinea in 'src\Caja\Lib\Ventas\inLibCajaStockLinea.pas',
  inLibCajaDescuentos in 'src\Caja\Lib\Ventas\inLibCajaDescuentos.pas',
  UniDataCajaSubsanacionImportes in 'src\Caja\DataModules\Ventas\UniDataCajaSubsanacionImportes.pas',
  UniDataCajaSubsanacionRepositorio in 'src\Caja\DataModules\Ventas\UniDataCajaSubsanacionRepositorio.pas',
  inMtoCajaSubsanacionVcl in 'src\Caja\Forms\Ventas\inMtoCajaSubsanacionVcl.pas',
  inLibCajaSubsanacion in 'src\Caja\Lib\Ventas\inLibCajaSubsanacion.pas',
  inLibCajaSubsanacionIntf in 'src\Caja\Lib\Contratos\inLibCajaSubsanacionIntf.pas',
  inLibMsgPersistenciaSubsanacionCaja in 'src\Caja\Lib\Ventas\inLibMsgPersistenciaSubsanacionCaja.pas',
  inLibMsgSubsanacionCaja in 'src\Caja\Lib\Ventas\inLibMsgSubsanacionCaja.pas',
  UniDataCajaConsultasRepositorio in 'src\Caja\DataModules\Consultas\UniDataCajaConsultasRepositorio.pas',
  inLibCajaRectificacion in 'src\Caja\Lib\Ventas\inLibCajaRectificacion.pas',
  inLibAvisoHuecosNumeracion in 'src\Caja\Lib\Ventas\inLibAvisoHuecosNumeracion.pas',
  inLibCajaEmpleadoOperacion in 'src\Caja\Lib\Ventas\inLibCajaEmpleadoOperacion.pas',
  inLibCajaOpeComposicion in 'src\Caja\Lib\Ventas\inLibCajaOpeComposicion.pas',
  inLibCajaEntradaIntf in 'src\Caja\Lib\Contratos\inLibCajaEntradaIntf.pas',
  inLibCajaEntrada in 'src\Caja\Lib\Ventas\inLibCajaEntrada.pas',
  inLibVentasApp in 'src\Caja\Lib\Ventas\inLibVentasApp.pas',
  inLibCajaLotes in 'src\Caja\Lib\Ventas\inLibCajaLotes.pas',
  inLibCajaCierreVenta in 'src\Caja\Lib\Ventas\inLibCajaCierreVenta.pas',
  inLibCriptoCurr in 'src\Lib\inLibCriptoCurr.pas',
  inLibJsonSeguro in 'src\Lib\inLibJsonSeguro.pas',
  inLibDivCurr in 'src\Lib\inLibDivCurr.pas',
  inMtoCajaSeleccionVale in 'src\Caja\Forms\Cobros\inMtoCajaSeleccionVale.pas' {frmMtoCajaSeleccionVale},
  inMtoInformesPersonalizadosTickets in
    'src\Caja\Forms\Configuracion\inMtoInformesPersonalizadosTickets.pas',
  inMtoEditorTicketTexto in
    'src\Caja\Forms\Configuracion\inMtoEditorTicketTexto.pas',
  inMtoCajaParam in 'src\Caja\Forms\Configuracion\inMtoCajaParam.pas' {frmMtoCajaParam},
  inLibCajaParam in 'src\Caja\Lib\Configuracion\inLibCajaParam.pas',
  inLibArqueoIntf in 'src\Caja\Lib\Contratos\inLibArqueoIntf.pas',
  inLibArqueoDesglose in 'src\Caja\Lib\Arqueos\inLibArqueoDesglose.pas',
  inLibArqueoRango in 'src\Caja\Lib\Arqueos\inLibArqueoRango.pas',
  inLibArqueoBitacora in 'src\Caja\Lib\Arqueos\inLibArqueoBitacora.pas',
  inLibArqueoBitacoraFrx in 'src\Caja\Lib\Arqueos\inLibArqueoBitacoraFrx.pas',
  UniDataArqueoBitacora in 'src\Caja\DataModules\Arqueos\UniDataArqueoBitacora.pas',
  UniDataArqueoRepositorio in 'src\Caja\DataModules\Arqueos\UniDataArqueoRepositorio.pas',
  inLibArqueoTicketIntf in 'src\Caja\Lib\Contratos\inLibArqueoTicketIntf.pas',
  UniDataArqueoTicketRepositorio in 'src\Caja\DataModules\Arqueos\UniDataArqueoTicketRepositorio.pas',
  inLibTiraCajaTicketIntf in 'src\Caja\Lib\Contratos\inLibTiraCajaTicketIntf.pas',
  UniDataTiraCajaTicketRepositorio in 'src\Caja\DataModules\Consultas\UniDataTiraCajaTicketRepositorio.pas',
  inLibTicketsCajaIntf in 'src\Caja\Lib\Contratos\inLibTicketsCajaIntf.pas',
  UniDataTicketsCajaRepositorio in 'src\Caja\DataModules\Ventas\UniDataTicketsCajaRepositorio.pas',
  inLibArqueo in 'src\Caja\Lib\Arqueos\inLibArqueo.pas',
  inLibArqueoTicket in 'src\Caja\Lib\Arqueos\inLibArqueoTicket.pas',
  inLibArqueoTicketPresentacion in 'src\Caja\Lib\Arqueos\inLibArqueoTicketPresentacion.pas',
  inLibArqueoTicketPresentacionTermica in 'src\Caja\Lib\Arqueos\inLibArqueoTicketPresentacionTermica.pas',
  inLibArqueoPersistencia in 'src\Caja\Lib\Arqueos\inLibArqueoPersistencia.pas',
  UniDataArqueoPersistencia in 'src\Caja\DataModules\Arqueos\UniDataArqueoPersistencia.pas',
  inLibGenerarTicketCaja in 'src\Caja\Lib\Ventas\inLibGenerarTicketCaja.pas',
  inLibReimpresionOperacionCaja in 'src\Caja\Lib\Ventas\inLibReimpresionOperacionCaja.pas',
  inLibTiraCajaTicket in 'src\Caja\Lib\Consultas\inLibTiraCajaTicket.pas',
  inMtoModalArqueo in 'src\Caja\Modals\Arqueos\inMtoModalArqueo.pas' {frmModalArqueo},
  inLibModalArqueoPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibModalArqueoPersistenciaIntf.pas',
  UniDataModalArqueoRepositorio in 'src\Caja\DataModules\Arqueos\UniDataModalArqueoRepositorio.pas',
  UniDataModalArqueoOperacion in 'src\Caja\DataModules\Arqueos\UniDataModalArqueoOperacion.pas',
  inMtoModalArqueosHistCaja in 'src\Caja\Modals\Arqueos\inMtoModalArqueosHistCaja.pas' {frmModalArqueosHistCaja},
  inMtoModalTiraCaja in 'src\Caja\Modals\Consultas\inMtoModalTiraCaja.pas' {frmModalTiraCaja},
  inMtoModalImpArqueos in 'src\Caja\Modals\Arqueos\inMtoModalImpArqueos.pas' {frmPrintArqueos},
  inLibInformesCajaPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibInformesCajaPersistenciaIntf.pas',
  UniDataInformesCajaRepositorio in 'src\Caja\DataModules\Consultas\UniDataInformesCajaRepositorio.pas',
  inLibGastoCajaPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibGastoCajaPersistenciaIntf.pas',
  UniDataGastoCajaRepositorio in 'src\Caja\DataModules\Arqueos\UniDataGastoCajaRepositorio.pas',
  inLibEntradaCambioPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibEntradaCambioPersistenciaIntf.pas',
  UniDataEntradaCambioRepositorio in 'src\Caja\DataModules\Cobros\UniDataEntradaCambioRepositorio.pas',
  inLibCajaPagosHistPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibCajaPagosHistPersistenciaIntf.pas',
  UniDataCajaPagosHistRepositorio in 'src\Caja\DataModules\Consultas\UniDataCajaPagosHistRepositorio.pas',
  inMtoModalImpSaldoVales in 'src\Caja\Modals\Consultas\inMtoModalImpSaldoVales.pas' {frmPrintSaldoVales},
  inMtoModalImpOperaciones in 'src\Caja\Modals\Consultas\inMtoModalImpOperaciones.pas' {frmPrintOperaciones},
  inMtoModalImpOperacionesVenta in 'src\Caja\Modals\Consultas\inMtoModalImpOperacionesVenta.pas' {frmPrintOperacionesVenta},
  inMtoModalImpTraspasoSolicitudes in 'src\Caja\Modals\Traspasos\inMtoModalImpTraspasoSolicitudes.pas' {frmPrintTraspasoSolicitudes},
  inMtoModalImpPagos in 'src\Caja\Modals\Cobros\inMtoModalImpPagos.pas' {frmPrintPagos},
  inMtoModalImpDepositos in 'src\Caja\Modals\Consultas\inMtoModalImpDepositos.pas' {frmPrintDepositos},
  inMtoModalEntradaCambio in 'src\Modals\inMtoModalEntradaCambio.pas' {frmModalEntradaCambio},
  inMtoModalGastoCaja in 'src\Caja\Modals\Arqueos\inMtoModalGastoCaja.pas' {frmModalGastoCaja},
  inMtoModalDevolucionTicket in 'src\Caja\Modals\Ventas\inMtoModalDevolucionTicket.pas' {frmModalDevolucionTicket},
  inMtoModalSeleccionVentaOrigen in 'src\Caja\Modals\Ventas\inMtoModalSeleccionVentaOrigen.pas' {frmModalSeleccionVentaOrigen},
  inMtoModalMotivoDevolucion in 'src\Caja\Modals\Ventas\inMtoModalMotivoDevolucion.pas' {frmModalMotivoDevolucion},
  inMtoModalDesgloseEfectivo in 'src\Caja\Modals\Arqueos\inMtoModalDesgloseEfectivo.pas' {frmModalDesgloseEfectivo},
  inMtoModalCambioIva in 'src\Caja\Modals\Ventas\inMtoModalCambioIva.pas' {frmModalCambioIva},
  inLibFacturaExcel in 'src\Lib\inLibFacturaExcel.pas',
  inLibDocCompraExcel in 'src\Lib\inLibDocCompraExcel.pas',
  inLibExportacionCompraModelo in 'src\Lib\inLibExportacionCompraModelo.pas',
  inLibImpuestosComun in 'src\Lib\inLibImpuestosComun.pas',
  inLibComprasImpuestos in 'src\Lib\inLibComprasImpuestos.pas',
  inLibComprasDirectas in 'src\Lib\inLibComprasDirectas.pas',
  inLibComprasDirectasInforme in 'src\Lib\inLibComprasDirectasInforme.pas',
  UniDataComprasDirectas in 'src\DataModules\UniDataComprasDirectas.pas',
  UniDataComprasAgricultores in
    'src\DataModules\UniDataComprasAgricultores.pas',
  inLibComprasDirectasFiscal in 'src\verifactu\inLibComprasDirectasFiscal.pas',
  UniDataComprasDirectasFiscal in 'src\DataModules\UniDataComprasDirectasFiscal.pas',
  inMtoComprasDirectasTerceros in 'src\Forms\inMtoComprasDirectasTerceros.pas',
  inLibVentasImpuestos in 'src\Lib\inLibVentasImpuestos.pas',
  inLibInventarioExcel in 'src\Lib\inLibInventarioExcel.pas',
  inLibTarifasCambiosExcel in 'src\Lib\inLibTarifasCambiosExcel.pas',
  inLibTarifasCambiosPeriodos in 'src\Lib\inLibTarifasCambiosPeriodos.pas',
  inLibDocumentosTrabajoExcel in 'src\Lib\inLibDocumentosTrabajoExcel.pas',
  inLibBalanceExcelComun in 'src\Lib\inLibBalanceExcelComun.pas',
  inLibBalanceCantidadesInforme in 'src\Lib\inLibBalanceCantidadesInforme.pas',
  inLibBalanceCantidades in 'src\Lib\inLibBalanceCantidades.pas',
  inLibBalanceAvisos in 'src\Lib\inLibBalanceAvisos.pas',
  inLibBalanceTallasExcel in 'src\Lib\inLibBalanceTallasExcel.pas',
  inLibBalanceSinTallasExcel in 'src\Lib\inLibBalanceSinTallasExcel.pas',
  inLibMovVentasArtExcel in 'src\Lib\inLibMovVentasArtExcel.pas',
  inLibInventarioNube in 'src\Lib\inLibInventarioNube.pas',
  inLibInventarioRecuentoLote in 'src\Lib\inLibInventarioRecuentoLote.pas',
  ts.core.sqlparser in 'src\Lib\sqlformatter\ts.core.sqlparser.pas',
  ts.core.sqlscanner in 'src\Lib\sqlformatter\ts.core.sqlscanner.pas',
  ts.core.sqltree in 'src\Lib\sqlformatter\ts.core.sqltree.pas',
  ts.core.utils in 'src\Lib\sqlformatter\ts.core.utils.pas',
  ts.editor.codeformatters in 'src\Lib\sqlformatter\ts.editor.codeformatters.pas',
  ts.editor.codeformatters.sql in 'src\Lib\sqlformatter\ts.editor.codeformatters.sql.pas',
  Backup.Engine in 'src\Lib\backup\Backup.Engine.pas',
  Backup.LecturaDatos in 'src\Lib\backup\Backup.LecturaDatos.pas',
  Core_Engine in 'src\Lib\backup\Core_Engine.pas',
  Backup.ComparacionDatos in 'src\Lib\backup\Backup.ComparacionDatos.pas',
  Core_Helpers in 'src\Lib\backup\Core_Helpers.pas',
  Providers_MySQL in 'src\Lib\backup\Providers_MySQL.pas',
  Providers_MySQL_Helpers in 'src\Lib\backup\Providers_MySQL_Helpers.pas',
  Core_Interfaces in 'src\Lib\backup\Core_Interfaces.pas',
  Backup.Types in 'src\Lib\backup\Backup.Types.pas',
  ScriptWriters in 'src\Lib\backup\ScriptWriters.pas',
  inLibEAN13 in 'src\Lib\inLibEAN13.pas',
  Vcl.Themes,
  Vcl.Styles,
  inMtoModalArticulosPropiedades in 'src\Modals\inMtoModalArticulosPropiedades.pas',
  inMtoModalVerificacionNif in 'src\Modals\inMtoModalVerificacionNif.pas',
  inLibArticulosVariaciones in 'src\Lib\inLibArticulosVariaciones.pas',
  inLibArticulosAtributosBasicos in 'src\Lib\inLibArticulosAtributosBasicos.pas',
  inLibArticulosAtributosBasicosIntf in 'src\Lib\inLibArticulosAtributosBasicosIntf.pas',
  inLibArticulosGuardadoIntf in 'src\Lib\inLibArticulosGuardadoIntf.pas',
  inLibArticulosGuardado in 'src\Lib\inLibArticulosGuardado.pas',
  inLibArticulosVisibilidad in 'src\Lib\inLibArticulosVisibilidad.pas',
  inLibStockConsultaInfo in 'src\Lib\inLibStockConsultaInfo.pas',
  inLibInventariosEntrada in 'src\Lib\inLibInventariosEntrada.pas',
  inLibInventariosEntradaDataSet in 'src\Lib\inLibInventariosEntradaDataSet.pas',
  inLibInventariosAplicacionIntf in 'src\Lib\inLibInventariosAplicacionIntf.pas',
  inLibInventariosAplicacion in 'src\Lib\inLibInventariosAplicacion.pas',
  UniDataStockConsultaInfo in 'src\DataModules\UniDataStockConsultaInfo.pas',
  inLibStockConsultaPersistenciaIntf in 'src\Lib\inLibStockConsultaPersistenciaIntf.pas',
  inLibStockConsultaEntradaIntf in 'src\Lib\inLibStockConsultaEntradaIntf.pas',
  inLibStockConsultaEntrada in 'src\Lib\inLibStockConsultaEntrada.pas',
  UniDataStockConsultaRepositorio in 'src\DataModules\UniDataStockConsultaRepositorio.pas',
  UniDataTraspasosPendientesConsulta in 'src\DataModules\UniDataTraspasosPendientesConsulta.pas',
  inLibTraspasosPendientesTexto in 'src\Lib\inLibTraspasosPendientesTexto.pas',
  inLibImpresionPersistenciaIntf in 'src\Lib\inLibImpresionPersistenciaIntf.pas',
  UniDataImpresionGuiasEnriquecedor in 'src\DataModules\UniDataImpresionGuiasEnriquecedor.pas',
  UniDataImpresionRepositorio in 'src\DataModules\UniDataImpresionRepositorio.pas',
  UniDataInformesGuiasRepositorio in 'src\DataModules\UniDataInformesGuiasRepositorio.pas',
  inLibAppParamPersistenciaIntf in 'src\Lib\inLibAppParamPersistenciaIntf.pas',
  UniDataAppParamRepositorio in 'src\DataModules\UniDataAppParamRepositorio.pas',
  UniDataAppParamGrupoUsuarioConsulta in 'src\DataModules\UniDataAppParamGrupoUsuarioConsulta.pas',
  inLibArticulosVariacionesIntf in 'src\Lib\inLibArticulosVariacionesIntf.pas',
  UniDataArticulosVariaciones in 'src\DataModules\UniDataArticulosVariaciones.pas',
  UniDataArticulosVariacionesGestor in 'src\DataModules\UniDataArticulosVariacionesGestor.pas',
  UniDataArticulosVariacionesSkuRepositorio in 'src\DataModules\UniDataArticulosVariacionesSkuRepositorio.pas',
  inLibArticulosCodigosBarras in 'src\Lib\inLibArticulosCodigosBarras.pas',
  inLibArticulosAltaTarifas in 'src\Lib\inLibArticulosAltaTarifas.pas',
  inLibStockCeldaDocumento in 'src\Lib\inLibStockCeldaDocumento.pas',
  inLibArticulosFiltro in 'src\Lib\inLibArticulosFiltro.pas',
  inMtoModalAceptCancel in 'src\Modals\inMtoModalAceptCancel.pas' {frmModalAceptCancel},
  inMtoModalPerfilArranque in
    'src\Modals\inMtoModalPerfilArranque.pas' {frmModalPerfilArranque},
  inLibPerfilesArranque in 'src\Lib\inLibPerfilesArranque.pas',
  inMtoModalGenerarSKUs in 'src\Modals\inMtoModalGenerarSKUs.pas' {frmMtoModalGenerarSKUS},
  EscPosScript in 'src\Lib\EscPosScript.pas',
  inLibPlantillasTicketTexto in 'src\Lib\inLibPlantillasTicketTexto.pas',
  inLibFTicket in 'src\Lib\inLibFTicket.pas',
  inLibTicketImagenFR in 'src\Lib\inLibTicketImagenFR.pas',
  UniDataTicketFacturaImpresion in 'src\DataModules\UniDataTicketFacturaImpresion.pas',
  inMtoCajaFormatosTicket in 'src\Caja\Forms\Configuracion\inMtoCajaFormatosTicket.pas',
  inLibPreviewTicket in 'src\Lib\inLibPreviewTicket.pas',
  inMtoPreviewTicket in 'src\Core\inMtoPreviewTicket.pas' {frmMtoPreviewTicket},
  inLibBuscarImpresora in 'src\Lib\inLibBuscarImpresora.pas',
  inLibDeteccionImpresora in 'src\Lib\inLibDeteccionImpresora.pas',
  inLibVentanaEspera in 'src\Lib\inLibVentanaEspera.pas',
  inLibProgresoBarraTareas in 'src\Lib\inLibProgresoBarraTareas.pas',
  inLibResumenSeleccionesInforme in
    'src\Lib\inLibResumenSeleccionesInforme.pas',
  inLibResumenSeleccionesFrx in 'src\Lib\inLibResumenSeleccionesFrx.pas',
  inLibResumenSeleccionesVcl in 'src\Lib\inLibResumenSeleccionesVcl.pas',
  inLibResumenSeleccionesHoja in
    'src\Lib\inLibResumenSeleccionesHoja.pas',
  inLibResumenSeleccionesCaja in
    'src\Caja\Lib\Arqueos\inLibResumenSeleccionesCaja.pas',
  inLibProcesoGeneradorEnMarcha in
    'src\Lib\inLibProcesoGeneradorEnMarcha.pas',
  inLibWebView2Loader in 'src\Lib\inLibWebView2Loader.pas',
  inLibMensajesVcl in 'src\Lib\inLibMensajesVcl.pas',
  inLibLineasEtiquetasVcl in 'src\Lib\inLibLineasEtiquetasVcl.pas',
  DelphiZXIngQRCode in 'src\Lib3par\DelphiZXIngQRCode.pas',
  uDJMSepa in 'src\Lib3par\uDJMSepa.pas',
  uDJMSepa1914XML in 'src\Lib3par\uDJMSepa1914XML.pas',
  uDJMSepa3414XML in 'src\Lib3par\uDJMSepa3414XML.pas',
  inLibGenerarTicket in 'src\Lib\inLibGenerarTicket.pas',
  inLibGenerarTicketIntf in 'src\Lib\inLibGenerarTicketIntf.pas',
  UniDataGenerarTicketRepositorio in 'src\DataModules\UniDataGenerarTicketRepositorio.pas',
  inLibFamiliasArbol in 'src\Lib\inLibFamiliasArbol.pas',
  inLibFamiliasArbolVcl in 'src\Lib\inLibFamiliasArbolVcl.pas',
  inMtoModalSelFamiliasArbol in 'src\Modals\inMtoModalSelFamiliasArbol.pas',
  inLibBusquedaDatosPersistenciaIntf in 'src\Lib\inLibBusquedaDatosPersistenciaIntf.pas',
  UniDataBusquedaDatosRepositorio in 'src\DataModules\UniDataBusquedaDatosRepositorio.pas',
  inLibGeneracionSkusPersistenciaIntf in 'src\Lib\inLibGeneracionSkusPersistenciaIntf.pas',
  inLibGeneracionSkus in 'src\Lib\inLibGeneracionSkus.pas',
  inLibAltaValorAtributoVcl in 'src\Lib\inLibAltaValorAtributoVcl.pas',
  UniDataGeneracionSkusRepositorio in 'src\DataModules\UniDataGeneracionSkusRepositorio.pas',
  inLibDistribuidorPersistenciaIntf in 'src\Lib\inLibDistribuidorPersistenciaIntf.pas',
  UniDataDistribuidorRepositorio in 'src\DataModules\UniDataDistribuidorRepositorio.pas',
  inLibMargenPersistenciaIntf in 'src\Lib\inLibMargenPersistenciaIntf.pas',
  UniDataAnalisisArticuloIASql in
    'src\DataModules\UniDataAnalisisArticuloIASql.pas',
  inLibAnalisisArticuloIA in 'src\Lib\inLibAnalisisArticuloIA.pas',
  inLibAnalisisProveedoresIA in 'src\Lib\inLibAnalisisProveedoresIA.pas',
  UniDataConsultaIA in 'src\DataModules\UniDataConsultaIA.pas',
  UniDataPedidosIA in 'src\DataModules\UniDataPedidosIA.pas',
  UniDataAltasIA in 'src\DataModules\UniDataAltasIA.pas',
  UniDataFotosIA in 'src\DataModules\UniDataFotosIA.pas',
  inLibGaleriaIA in 'src\Lib\inLibGaleriaIA.pas',
  UniDataProveedoresIA in 'src\DataModules\UniDataProveedoresIA.pas',
  inMtoIncidenciaIA in 'src\Core\inMtoIncidenciaIA.pas',
  inMtoAjustesIA in 'src\Core\inMtoAjustesIA.pas',
  inMtoAsistenteVcl in 'src\Core\inMtoAsistenteVcl.pas',
  inLibEscritorioSuite in 'src\Lib\inLibEscritorioSuite.pas',
  inLibCanalAsistente in 'src\Lib\inLibCanalAsistente.pas',
  inLibPuestoIA in 'src\Lib\inLibPuestoIA.pas',
  inLibVistaPuestoIA in 'src\Lib\inLibVistaPuestoIA.pas',
  inLibServidorMcp in 'src\Lib\inLibServidorMcp.pas',
  inLibMargenTarifa in 'src\Lib\inLibMargenTarifa.pas',
  inLibTicketLotes in 'src\Lib\inLibTicketLotes.pas',
  inLibPromocionTicket in 'src\Lib\inLibPromocionTicket.pas',
  inLibTicketDesgloseIva in 'src\Lib\inLibTicketDesgloseIva.pas',
  inLibPropuestaTraspasoLotes in 'src\Lib\inLibPropuestaTraspasoLotes.pas',
  UniDataPedidosAlbaranLotes in 'src\DataModules\UniDataPedidosAlbaranLotes.pas',
  UniDataMargenRepositorio in 'src\DataModules\UniDataMargenRepositorio.pas',
  inLibDestinosFiltrosPersistenciaIntf in 'src\Lib\inLibDestinosFiltrosPersistenciaIntf.pas',
  UniDataDestinosFiltrosRepositorio in 'src\DataModules\UniDataDestinosFiltrosRepositorio.pas',
  inLibFiltroArticulosPersistenciaIntf in 'src\Lib\inLibFiltroArticulosPersistenciaIntf.pas',
  UniDataFiltroArticulosRepositorio in 'src\DataModules\UniDataFiltroArticulosRepositorio.pas',
  inLibGuiasPersistenciaIntf in 'src\Lib\inLibGuiasPersistenciaIntf.pas',
  UniDataGuiasRepositorio in 'src\DataModules\UniDataGuiasRepositorio.pas',
  inLibDestinoEnvioPersistenciaIntf in 'src\Lib\inLibDestinoEnvioPersistenciaIntf.pas',
  UniDataDestinoEnvioRepositorio in 'src\DataModules\UniDataDestinoEnvioRepositorio.pas',
  inLibSeleccionFamiliaPersistenciaIntf in 'src\Lib\inLibSeleccionFamiliaPersistenciaIntf.pas',
  UniDataSeleccionFamiliaRepositorio in 'src\DataModules\UniDataSeleccionFamiliaRepositorio.pas',
  inLibSerieFechaFacturaPersistenciaIntf in 'src\Lib\inLibSerieFechaFacturaPersistenciaIntf.pas',
  UniDataSerieFechaFacturaRepositorio in 'src\DataModules\UniDataSerieFechaFacturaRepositorio.pas',
  inLibSeleccionAlmacenPersistenciaIntf in 'src\Lib\inLibSeleccionAlmacenPersistenciaIntf.pas',
  UniDataSeleccionAlmacenRepositorio in 'src\DataModules\UniDataSeleccionAlmacenRepositorio.pas',
  inLibFacturacionAlbaranesFechasPersistenciaIntf in 'src\Lib\inLibFacturacionAlbaranesFechasPersistenciaIntf.pas',
  UniDataFacturacionAlbaranesFechasRepositorio in 'src\DataModules\UniDataFacturacionAlbaranesFechasRepositorio.pas',
  inLibFacturacionAlbaranesCompraPersistenciaIntf in 'src\Lib\inLibFacturacionAlbaranesCompraPersistenciaIntf.pas',
  UniDataFacturacionAlbaranesCompraRepositorio in 'src\DataModules\UniDataFacturacionAlbaranesCompraRepositorio.pas',
  inLibAbonoDevolucionCompraPersistenciaIntf in 'src\Lib\inLibAbonoDevolucionCompraPersistenciaIntf.pas',
  UniDataAbonoDevolucionCompraRepositorio in 'src\DataModules\UniDataAbonoDevolucionCompraRepositorio.pas',
  inLibCargaEfectosRemesaPersistenciaIntf in 'src\Lib\inLibCargaEfectosRemesaPersistenciaIntf.pas',
  UniDataCargaEfectosRemesaRepositorio in 'src\DataModules\UniDataCargaEfectosRemesaRepositorio.pas',
  inLibConsultaFacturasOperacionesPersistenciaIntf in 'src\Lib\inLibConsultaFacturasOperacionesPersistenciaIntf.pas',
  UniDataConsultaFacturasOperacionesRepositorio in 'src\DataModules\UniDataConsultaFacturasOperacionesRepositorio.pas',
  inLibSeriesEmpresaPersistenciaIntf in 'src\Lib\inLibSeriesEmpresaPersistenciaIntf.pas',
  UniDataSeriesEmpresaRepositorio in 'src\DataModules\UniDataSeriesEmpresaRepositorio.pas',
  inLibEntradaAlbaranVentaPersistenciaIntf in 'src\Lib\inLibEntradaAlbaranVentaPersistenciaIntf.pas',
  UniDataEntradaAlbaranVentaRepositorio in 'src\DataModules\UniDataEntradaAlbaranVentaRepositorio.pas',
  inLibClientesPersistenciaIntf in 'src\Lib\inLibClientesPersistenciaIntf.pas',
  inMtoModalAltaRapidaCliente in 'src\Modals\inMtoModalAltaRapidaCliente.pas',
  UniDataClientesAltaRapida in 'src\DataModules\UniDataClientesAltaRapida.pas',
  inLibClientesAltaRapida in 'src\Lib\inLibClientesAltaRapida.pas',
  UniDataClientesRepositorio in 'src\DataModules\UniDataClientesRepositorio.pas',
  inLibSeleccionBancoEmpresaPersistenciaIntf in 'src\Lib\inLibSeleccionBancoEmpresaPersistenciaIntf.pas',
  UniDataSeleccionBancoEmpresaRepositorio in 'src\DataModules\UniDataSeleccionBancoEmpresaRepositorio.pas',
  inLibOperacionesCajaSkuPersistenciaIntf in 'src\Lib\inLibOperacionesCajaSkuPersistenciaIntf.pas',
  UniDataOperacionesCajaSkuRepositorio in 'src\DataModules\UniDataOperacionesCajaSkuRepositorio.pas',
  inLibMovimientosSkuPersistenciaIntf in 'src\Lib\inLibMovimientosSkuPersistenciaIntf.pas',
  UniDataMovimientosSkuRepositorio in 'src\DataModules\UniDataMovimientosSkuRepositorio.pas',
  inLibListadoVentasPersistenciaIntf in 'src\Lib\inLibListadoVentasPersistenciaIntf.pas',
  UniDataConsultaCancelable in 'src\DataModules\UniDataConsultaCancelable.pas',
  UniDataListadoVentasRepositorio in 'src\DataModules\UniDataListadoVentasRepositorio.pas',
  inLibFacturacionTicketPersistenciaIntf in 'src\Lib\inLibFacturacionTicketPersistenciaIntf.pas',
  UniDataFacturacionTicketRepositorio in 'src\DataModules\UniDataFacturacionTicketRepositorio.pas',
  UniDataCargaMasivaArticulosRepositorio in 'src\DataModules\UniDataCargaMasivaArticulosRepositorio.pas',
  inLibGenerarTicketBD in 'src\Lib\inLibGenerarTicketBD.pas',
  inLibCorreoTickets in 'src\Lib\inLibCorreoTickets.pas',
  inLibCorreoDocumentoIntf in 'src\Lib\inLibCorreoDocumentoIntf.pas',
  inLibCorreoDocumentoVcl in 'src\Lib\inLibCorreoDocumentoVcl.pas',
  inLibCorreoTicketPreviewVcl in 'src\Lib\inLibCorreoTicketPreviewVcl.pas',
  UniDataCorreoDocumento in 'src\DataModules\UniDataCorreoDocumento.pas',
  inLibCorreoValidacion in 'src\Lib\inLibCorreoValidacion.pas',
  inLibViraCashApi in 'src\Lib\inLibViraCashApi.pas',
  inLibErroresHttp in 'src\Lib\inLibErroresHttp.pas',
  inLibTraduccionesDescarga in 'src\Lib\inLibTraduccionesDescarga.pas',
  inLibVentasWsJsonIntf in 'src\Lib\inLibVentasWsJsonIntf.pas',
  inLibVentasWsJson in 'src\Lib\inLibVentasWsJson.pas',
  UniDataVentasWsJson in 'src\DataModules\UniDataVentasWsJson.pas',
  inLibVentasWsColaIntf in 'src\Lib\inLibVentasWsColaIntf.pas',
  UniDataVentasWsCola in 'src\DataModules\UniDataVentasWsCola.pas',
  inLibVentasWsColaHistorialIntf in 'src\Lib\inLibVentasWsColaHistorialIntf.pas',
  UniDataVentasWsColaHistorial in 'src\DataModules\UniDataVentasWsColaHistorial.pas',
  UniDataVentasWsColaMonitor in 'src\DataModules\UniDataVentasWsColaMonitor.pas' {dmVentasWsColaMonitor: TdmVentasWsColaMonitor},
  inMtoVentasWsCola in 'src\Forms\inMtoVentasWsCola.pas' {frmMtoVentasWsCola},
  UniDataVentasWsSesion in 'src\DataModules\UniDataVentasWsSesion.pas',
  inLibVentasWsCola in 'src\Lib\inLibVentasWsCola.pas',
  inLibPrestaCatalogoIntf in 'src\Lib\inLibPrestaCatalogoIntf.pas',
  inLibPrestaCatalogo in 'src\Lib\inLibPrestaCatalogo.pas',
  inLibPrestaCatalogoAltaIntf in 'src\Lib\inLibPrestaCatalogoAltaIntf.pas',
  inLibPrestaCatalogoAlta in 'src\Lib\inLibPrestaCatalogoAlta.pas',
  inLibColasHistorialIntf in 'src\Lib\inLibColasHistorialIntf.pas',
  inLibPrestaShopColaHistorialIntf in 'src\Lib\inLibPrestaShopColaHistorialIntf.pas',
  UniDataPrestaShopColaHistorial in 'src\DataModules\UniDataPrestaShopColaHistorial.pas',
  inLibPrestaShopTransporteHistorial in 'src\Lib\inLibPrestaShopTransporteHistorial.pas',
  inLibPrestaShopAltaArticuloIntf in 'src\Lib\inLibPrestaShopAltaArticuloIntf.pas',
  UniDataPrestaShopAltaArticulo in 'src\DataModules\UniDataPrestaShopAltaArticulo.pas',
  UniDataPrestaShopPrecioCondicional in 'src\DataModules\UniDataPrestaShopPrecioCondicional.pas',
  inLibPrestaShopColaIntf in 'src\Lib\inLibPrestaShopColaIntf.pas',
  inLibPrestaShopColaSenal in 'src\Lib\inLibPrestaShopColaSenal.pas',
  inLibColaEnviarYa in 'src\Lib\inLibColaEnviarYa.pas',
  inLibColaEnviarYaVcl in 'src\Lib\inLibColaEnviarYaVcl.pas',
  inLibColasSenal in 'src\Lib\inLibColasSenal.pas',
  UniDataColaEnviarYa in 'src\DataModules\UniDataColaEnviarYa.pas',
  inLibPrestaShopCierre in 'src\Lib\inLibPrestaShopCierre.pas',
  UniDataPrestaShopCola in 'src\DataModules\UniDataPrestaShopCola.pas',
  UniDataPrestaShopColaMonitor in 'src\DataModules\UniDataPrestaShopColaMonitor.pas' {dmPrestaShopColaMonitor: TdmPrestaShopColaMonitor},
  inMtoPrestaShopCola in 'src\Forms\inMtoPrestaShopCola.pas' {frmMtoPrestaShopCola},
  UniDataPrestaShopSesion in 'src\DataModules\UniDataPrestaShopSesion.pas',
  UniDataPrestaShopEncolado in 'src\DataModules\UniDataPrestaShopEncolado.pas',
  UniDataAtributosSkuEnlace in 'src\DataModules\UniDataAtributosSkuEnlace.pas',
  inLibPrestaShopCola in 'src\Lib\inLibPrestaShopCola.pas',
  inLibCanalesHilo in 'src\Lib\inLibCanalesHilo.pas',
  inLibCanalesApi in 'src\Lib\inLibCanalesApi.pas',
  inLibCanalShopify in 'src\Lib\inLibCanalShopify.pas',
  inLibCanalAmazon in 'src\Lib\inLibCanalAmazon.pas',
  inLibCanalAliExpress in 'src\Lib\inLibCanalAliExpress.pas',
  UniDataCanalesBase in 'src\DataModules\UniDataCanalesBase.pas',
  UniDataCanalesCatalogo in 'src\DataModules\UniDataCanalesCatalogo.pas',
  UniDataCanalesPedidos in 'src\DataModules\UniDataCanalesPedidos.pas',
  UniDataCanales in 'src\DataModules\UniDataCanales.pas',
  inLibXades in 'src\Lib\inLibXades.pas',
  inLibDocumentoFiscal in 'src\Lib\inLibDocumentoFiscal.pas',
  inLibRelojFiscal in 'src\Lib\inLibRelojFiscal.pas',
  inLibFacturaePersistenciaIntf in 'src\Lib\inLibFacturaePersistenciaIntf.pas',
  UniDataFacturaeRepositorio in 'src\DataModules\UniDataFacturaeRepositorio.pas',
  inLibFacturae in 'src\Lib\inLibFacturae.pas',
  inLibVerifactuNoVerifactuExportIntf in 'src\verifactu\inLibVerifactuNoVerifactuExportIntf.pas',
  UniDataVerifactuNoVerifactuExport in 'src\verifactu\UniDataVerifactuNoVerifactuExport.pas',
  inLibVerifactuNoVerifactuExport in 'src\Lib\inLibVerifactuNoVerifactuExport.pas',
  inLibVerifactuNoVerifactuVerify in 'src\Lib\inLibVerifactuNoVerifactuVerify.pas',
  inLibVerificacionXadesNoVerifactu in 'src\Lib\inLibVerificacionXadesNoVerifactu.pas',
  inLibVerifactuInstalacion in 'src\verifactu\inLibVerifactuInstalacion.pas',
  inLibVerifactuTipos in 'src\verifactu\inLibVerifactuTipos.pas',
  inLibVerifactu in 'src\verifactu\inLibVerifactu.pas',
  inLibVerifactuRegistroEventos in 'src\verifactu\inLibVerifactuRegistroEventos.pas',
  inLibVerifactuEnvio in 'src\verifactu\inLibVerifactuEnvio.pas',
  inLibVerifactuConstruccionEnvio in 'src\verifactu\inLibVerifactuConstruccionEnvio.pas',
  inLibSiiConstruccionEnvio in 'src\verifactu\inLibSiiConstruccionEnvio.pas',
  inLibVerifactuColaIntf in 'src\verifactu\inLibVerifactuColaIntf.pas',
  inLibVerifactuSubsanacionIntf in 'src\verifactu\inLibVerifactuSubsanacionIntf.pas',
  inLibVerifactuCola in 'src\verifactu\inLibVerifactuCola.pas',
  UniDataVerifactuColaRepositorio in 'src\verifactu\UniDataVerifactuColaRepositorio.pas',
  UniDataVerifactuSubsanacionRepositorio in 'src\verifactu\UniDataVerifactuSubsanacionRepositorio.pas',
  inLibVerifactuEsquemaIntf in 'src\verifactu\inLibVerifactuEsquemaIntf.pas',
  UniDataVerifactuEsquema in 'src\verifactu\UniDataVerifactuEsquema.pas',
  UniDataVerifactuColaProcesador in 'src\verifactu\UniDataVerifactuColaProcesador.pas',
  UniDataVerifactuColaResultados in 'src\verifactu\UniDataVerifactuColaResultados.pas',
  UniDataVerifactuResultadosEnvioOperacion in 'src\verifactu\UniDataVerifactuResultadosEnvioOperacion.pas',
  UniDataVerifactuResultadosEnvioPersistencia in 'src\verifactu\UniDataVerifactuResultadosEnvioPersistencia.pas',
  UniDataVerifactuSubsanacionResultados in 'src\verifactu\UniDataVerifactuSubsanacionResultados.pas',
  inLibVerifactuReintentos in 'src\verifactu\inLibVerifactuReintentos.pas',
  UniDataVerifactuColaOperaciones in 'src\verifactu\UniDataVerifactuColaOperaciones.pas',
  inLibEmisionFiscalIntf in 'src\verifactu\inLibEmisionFiscalIntf.pas',
  inLibEmisionFiscal in 'src\verifactu\inLibEmisionFiscal.pas',
  inMtoVerifactuCola in 'src\verifactu\inMtoVerifactuCola.pas' {frmMtoVerifactuCola},
  UniDataVerifactuCola in 'src\verifactu\UniDataVerifactuCola.pas' {dmVerifactuCola: TDataModule},
  inMtoVerifactuLog in 'src\verifactu\inMtoVerifactuLog.pas' {frmMtoVerifactuLog},
  UniDataVerifactuLog in 'src\verifactu\UniDataVerifactuLog.pas' {dmVerifactuLog: TDataModule},
  inMtoModalVerifactuDecl in 'src\Modals\inMtoModalVerifactuDecl.pas' {frmModalVerifactuDecl},
  inMtoModalAyudaWeb in 'src\Modals\inMtoModalAyudaWeb.pas'
    {frmModalAyudaWeb},
  inMtoModalDescargaTraduccion in 'src\Modals\inMtoModalDescargaTraduccion.pas' {frmModalDescargaTraduccion},
  inMtoModalFacturarTicket in 'src\Modals\inMtoModalFacturarTicket.pas' {frmModalFacturarTicket},
  inMtoModalSerieFechaFactura in 'src\Modals\inMtoModalSerieFechaFactura.pas' {frmModalSerieFechaFactura},
  inMtoModalOpcionesDocumento in 'src\Modals\inMtoModalOpcionesDocumento.pas' {frmModalOpcionesDocumento},
  inLibOpcionesDocumentoIntf in 'src\Lib\inLibOpcionesDocumentoIntf.pas',
  inLibOpcionesDocumento in 'src\Lib\inLibOpcionesDocumento.pas',
  inLibCamposAdicionalesDocumentoVcl in 'src\Lib\inLibCamposAdicionalesDocumentoVcl.pas',
  inLibMsgOpcionesDocumento in 'src\Lib\inLibMsgOpcionesDocumento.pas',
  UniDataOpcionesDocumentoRepositorio in 'src\DataModules\UniDataOpcionesDocumentoRepositorio.pas',
  inLibData in 'src\Lib\inLibData.pas',
  inLibAppParam in 'src\Lib\inLibAppParam.pas',
  inLibTrufaClasificacion in 'src\Lib\inLibTrufaClasificacion.pas',
  inLibControladorTrufa in 'src\Lib\inLibControladorTrufa.pas',
  UniDataTrufaClasificacion in 'src\DataModules\UniDataTrufaClasificacion.pas',
  inLibTrufaImpresion in 'src\Lib\inLibTrufaImpresion.pas',
  inMtoTrufaClasificacion in 'src\Forms\inMtoTrufaClasificacion.pas' {frmTrufaClasificacion},
  inMtoTrufaRecogidas in 'src\Forms\inMtoTrufaRecogidas.pas' {frmTrufaRecogidas},
  inLibTrazabilidad in 'src\Lib\inLibTrazabilidad.pas',
  inLibTrazabilidadAlta in 'src\Lib\inLibTrazabilidadAlta.pas',
  inLibGs1 in 'src\Lib\inLibGs1.pas',
  inLibLecturaGs1Pendiente in 'src\Lib\inLibLecturaGs1Pendiente.pas',
  inLibSeriesCodigosBarras in 'src\Lib\inLibSeriesCodigosBarras.pas',
  inLibLotesPersistenciaIntf in 'src\Lib\inLibLotesPersistenciaIntf.pas',
  inLibLotesVisualIntf in 'src\Lib\inLibLotesVisualIntf.pas',
  inLibAsignacionLoteLectura in 'src\Lib\inLibAsignacionLoteLectura.pas',
  inLibArticuloTrazabilidadVcl in 'src\Lib\inLibArticuloTrazabilidadVcl.pas',
  inLibArticuloLotesVcl in 'src\Lib\inLibArticuloLotesVcl.pas',
  inMtoModalHistoricoLote in 'src\Modals\inMtoModalHistoricoLote.pas',
  inLibLotesLineaDocumento in 'src\Lib\inLibLotesLineaDocumento.pas',
  inLibTrazabilidadDocumento in 'src\Lib\inLibTrazabilidadDocumento.pas',
  inLibTrazabilidadDocumentoUniDAC in 'src\Lib\inLibTrazabilidadDocumentoUniDAC.pas',
  UniDataReposicionAutomatica in
    'src\DataModules\UniDataReposicionAutomatica.pas',
  UniDataMovimientosLote in 'src\DataModules\UniDataMovimientosLote.pas',
  inLibMsgTrazabilidad in 'src\Lib\inLibMsgTrazabilidad.pas',
  UniDataLotesRepositorio in 'src\DataModules\UniDataLotesRepositorio.pas',
  inMtoModalSeleccionLote in 'src\Modals\inMtoModalSeleccionLote.pas',
  inMtoModalAltaSeries in 'src\Modals\inMtoModalAltaSeries.pas',
  inLibUnidadesMedida in 'src\Lib\inLibUnidadesMedida.pas',
  inLibPrecioUnidad in 'src\Lib\inLibPrecioUnidad.pas',
  UniDataPrecioUnidad in 'src\DataModules\UniDataPrecioUnidad.pas',
  inLibGridCantidad in 'src\Lib\inLibGridCantidad.pas',
  inLibGridPrecioSinIva in 'src\Lib\inLibGridPrecioSinIva.pas',
  inLibTotalMaximoLinea in 'src\Lib\inLibTotalMaximoLinea.pas',
  UniDataTotalMaximoLinea in 'src\DataModules\UniDataTotalMaximoLinea.pas',
  inMtoAppParam in 'src\Core\inMtoAppParam.pas' {frmMtoAppParam},
  inLibPathTokens in 'src\Lib\inLibPathTokens.pas',
  uGenericIfThen in 'src\Lib\uGenericIfThen.pas',
  UniDataConsultaOpe in 'src\DataModules\UniDataConsultaOpe.pas' {dmConsultaOpe: TDataModule},
  inMtoConsultaOpe in 'src\Forms\inMtoConsultaOpe.pas' {frmConsultaOpe},
  inLibVentasCalendarioIntf in 'src\Lib\inLibVentasCalendarioIntf.pas',
  UniDataVentasCalendario in 'src\DataModules\UniDataVentasCalendario.pas',
  inLibVentasCalendario in 'src\Lib\inLibVentasCalendario.pas',
  inLibLayoutForm in 'src\Lib\inLibLayoutForm.pas',
  inMtoInventarios in 'src\Forms\inMtoInventarios.pas' {frmMtoInventarios},
  inMtoInventariosEntradaVcl in 'src\Forms\inMtoInventariosEntradaVcl.pas',
  inMtoInventariosImportacionVcl in 'src\Forms\inMtoInventariosImportacionVcl.pas',
  inMtoModalFechaHoraRecuento in 'src\Modals\inMtoModalFechaHoraRecuento.pas' {frmModalFechaHoraRecuento},
  inMtoModalRevalorizacionInventario in 'src\Modals\inMtoModalRevalorizacionInventario.pas' {frmModalRevalorizacionInventario},
  inMtoModalImpSimulacionValoracion in 'src\Modals\inMtoModalImpSimulacionValoracion.pas' {frmPrintSimulacionValoracion},
  UniDataInventarios in 'src\DataModules\UniDataInventarios.pas' {dmInventarios: TDataModule},
  inMtoAtributosConjuntos in 'src\Forms\inMtoAtributosConjuntos.pas' {frmMtoAtributosConjuntos},
  UniDataAtributosConjuntos in 'src\DataModules\UniDataAtributosConjuntos.pas' {dmAtributosConjuntos: TDataModule},
  inMtoColoresBasicos in 'src\Forms\inMtoColoresBasicos.pas'
    {frmMtoColoresBasicos},
  UniDataColoresBasicos in 'src\DataModules\UniDataColoresBasicos.pas'
    {dmColoresBasicos: TDataModule},
  UniDataAtributosBasicosUso in
    'src\DataModules\UniDataAtributosBasicosUso.pas',
  inMtoAtributosBasicos in 'src\Forms\inMtoAtributosBasicos.pas' {frmMtoAtributosBasicos},
  UniDataAtributosBasicos in 'src\DataModules\UniDataAtributosBasicos.pas' {dmAtributosBasicos: TDataModule},
  inMtoVariaciones in 'src\Forms\inMtoVariaciones.pas' {frmMtoVariaciones},
  UniDataVariaciones in 'src\DataModules\UniDataVariaciones.pas' {dmVariaciones: TdmVariaciones},
  inMtoPropiedades in 'src\Forms\inMtoPropiedades.pas' {frmMtoPropiedades},
  UniDataPropiedades in 'src\DataModules\UniDataPropiedades.pas' {dmPropiedades: TDataModule},
  inMtoPropiedadesValores in 'src\Forms\inMtoPropiedadesValores.pas' {frmMtoPropiedadesValores},
  UniDataPropiedadesValores in 'src\DataModules\UniDataPropiedadesValores.pas' {dmPropiedadesValores: TDataModule},
  inMtoMovimientosAlmacen in 'src\Forms\inMtoMovimientosAlmacen.pas' {frmMtoMovimientosAlmacen},
  UniDataMovimientosAlmacen in 'src\DataModules\UniDataMovimientosAlmacen.pas' {dmMovimientosAlmacen: TDataModule},
  inMtoDocumentosTrabajo in 'src\Forms\inMtoDocumentosTrabajo.pas' {frmMtoDocumentosTrabajo},
  UniDataDocumentosTrabajo in 'src\DataModules\UniDataDocumentosTrabajo.pas' {dmDocumentosTrabajo: TdmDocumentosTrabajo},
  inMtoDepositosCliente in 'src\Forms\inMtoDepositosCliente.pas' {frmMtoDepositosCliente},
  UniDataDepositosCliente in 'src\DataModules\UniDataDepositosCliente.pas' {dmDepositosCliente: TDataModule},
  inMtoAlbaranes in 'src\Forms\inMtoAlbaranes.pas' {frmMtoAlbaranes},
  UniDataAlbaranes in 'src\DataModules\UniDataAlbaranes.pas' {dmAlbaranes: TdmAlbaranes},
  inLibAlbaranesVentaPresentacionArticulo in 'src\Lib\inLibAlbaranesVentaPresentacionArticulo.pas',
  inLibAlbaranesVentaPresentacionMovimientos in 'src\Lib\inLibAlbaranesVentaPresentacionMovimientos.pas',
  UniDataAlbaranesVentaMovimientos in 'src\DataModules\UniDataAlbaranesVentaMovimientos.pas',
  inMtoAlbaranesCompra in 'src\Forms\inMtoAlbaranesCompra.pas' {frmMtoAlbaranesCompra},
  UniDataAlbaranesCompra in 'src\DataModules\UniDataAlbaranesCompra.pas' {dmAlbaranesCompra: TdmAlbaranesCompra},
  UniDataAlbaranesCompraMovimientos in 'src\DataModules\UniDataAlbaranesCompraMovimientos.pas',
  UniDataAlbaranesCompraMovimientosSql in 'src\DataModules\UniDataAlbaranesCompraMovimientosSql.pas',
  UniDataFacturasCompraMovimientos in 'src\DataModules\UniDataFacturasCompraMovimientos.pas',
  UniDataDevolucionesCompraMovimientosSql in 'src\DataModules\UniDataDevolucionesCompraMovimientosSql.pas',
  UniDataDevolucionesCompraMovimientos in 'src\DataModules\UniDataDevolucionesCompraMovimientos.pas',
  inLibDevolucionesCompraPresentacionFlujo in 'src\Lib\inLibDevolucionesCompraPresentacionFlujo.pas',
  inMtoDevolucionesCompra in 'src\Forms\inMtoDevolucionesCompra.pas' {frmMtoDevolucionesCompra},
  inMtoDevolucionesCompraSeleccionVcl in 'src\Forms\inMtoDevolucionesCompraSeleccionVcl.pas',
  inMtoDevolucionesCompraAbonoVcl in 'src\Forms\inMtoDevolucionesCompraAbonoVcl.pas',
  UniDataDevolucionesCompra in 'src\DataModules\UniDataDevolucionesCompra.pas' {dmDevolucionesCompra: TdmDevolucionesCompra},
  inMtoFacturasCompra in 'src\Forms\inMtoFacturasCompra.pas' {frmMtoFacturasCompra},
  inMtoFacturasCompraPagosVcl in 'src\Forms\inMtoFacturasCompraPagosVcl.pas',
  UniDataFacturasCompra in 'src\DataModules\UniDataFacturasCompra.pas' {dmFacturasCompra: TdmFacturasCompra},
  inMtoEfectosCompra in 'src\Forms\inMtoEfectosCompra.pas' {frmMtoEfectosCompra},
  UniDataEfectosCompra in 'src\DataModules\UniDataEfectosCompra.pas' {dmEfectosCompra: TdmEfectosCompra},
  inLibEfectosCalculo in 'src\Lib\inLibEfectosCalculo.pas',
  inMtoRemesasCompra in 'src\Forms\inMtoRemesasCompra.pas' {frmMtoRemesasCompra},
  UniDataRemesasCompra in 'src\DataModules\UniDataRemesasCompra.pas' {dmRemesasCompra: TdmRemesasCompra},
  inMtoEfectosVenta in 'src\Forms\inMtoEfectosVenta.pas' {frmMtoEfectosVenta},
  UniDataEfectosVenta in 'src\DataModules\UniDataEfectosVenta.pas' {dmEfectosVenta: TdmEfectosVenta},
  inMtoRemesasVenta in 'src\Forms\inMtoRemesasVenta.pas' {frmMtoRemesasVenta},
  UniDataRemesasVenta in 'src\DataModules\UniDataRemesasVenta.pas' {dmRemesasVenta: TdmRemesasVenta},
  inMtoModalFacturarAlbaranes in 'src\Modals\inMtoModalFacturarAlbaranes.pas' {frmModalFacturarAlbaranes},
  inMtoModalCargarEfectosRemesa in 'src\Modals\inMtoModalCargarEfectosRemesa.pas' {frmModalCargarEfectosRemesa},
  inMtoModalSeleccionarBanco in 'src\Modals\inMtoModalSeleccionarBanco.pas' {frmModalSeleccionarBanco},
  inMtoModalRegistrarPago in 'src\Modals\inMtoModalRegistrarPago.pas' {frmModalRegistrarPago},
  inMtoModalSepaRemesaVenta in 'src\Modals\inMtoModalSepaRemesaVenta.pas',
  inMtoPedidosCompra in 'src\Forms\inMtoPedidosCompra.pas' {frmMtoPedidosCompra},
  inMtoPedidosCompraRecepcionVcl in 'src\Forms\inMtoPedidosCompraRecepcionVcl.pas',
  UniDataPedidosCompra in 'src\DataModules\UniDataPedidosCompra.pas' {dmPedidosCompra: TdmPedidosCompra},
  UniDataPedidosCompraPendientes in 'src\DataModules\UniDataPedidosCompraPendientes.pas',
  UniDataPedidosCompraAlbaranComun in 'src\DataModules\UniDataPedidosCompraAlbaranComun.pas',
  UniDataPedidosCompraCreacionAlbaran in 'src\DataModules\UniDataPedidosCompraCreacionAlbaran.pas',
  UniDataPedidosCompraIncorporacionAlbaran in 'src\DataModules\UniDataPedidosCompraIncorporacionAlbaran.pas',
  UniDataPedidosCompraIncorporacionEscritura in 'src\DataModules\UniDataPedidosCompraIncorporacionEscritura.pas',
  UniDataPedidosCompraRecepcion in 'src\DataModules\UniDataPedidosCompraRecepcion.pas',
  UniDataPedidosCompraRecepcionLotes in 'src\DataModules\UniDataPedidosCompraRecepcionLotes.pas',
  inLibPedidosCompraRecepcionLotes in 'src\Lib\inLibPedidosCompraRecepcionLotes.pas',
  UniDataPedidosCompraFlujoTransaccion in 'src\DataModules\UniDataPedidosCompraFlujoTransaccion.pas',
  inLibPedidosCompraPresentacionOperacion in 'src\Lib\inLibPedidosCompraPresentacionOperacion.pas',
  inLibPedidosCompraPresentacionRecepcion in 'src\Lib\inLibPedidosCompraPresentacionRecepcion.pas',
  inLibPedidosCompraPresentacionCantidades in 'src\Lib\inLibPedidosCompraPresentacionCantidades.pas',
  UniDataPedidosCompraOperaciones in 'src\DataModules\UniDataPedidosCompraOperaciones.pas',
  inMtoModalSelAlmacenPedido in 'src\Modals\inMtoModalSelAlmacenPedido.pas' {frmModalSelAlmacenPedido},
  inMtoModalSelAlmacenAlbaran in 'src\Modals\inMtoModalSelAlmacenAlbaran.pas' {frmModalSelAlmacenAlbaran},
  inLibPedidosCompraIntf in 'src\Lib\inLibPedidosCompraIntf.pas',
  inLibPedidosCompraRecepcionIntf in 'src\Lib\inLibPedidosCompraRecepcionIntf.pas',
  inLibPedidosCompra in 'src\Lib\inLibPedidosCompra.pas',
  inLibGridPivoteCompraPersistenciaIntf in 'src\Lib\inLibGridPivoteCompraPersistenciaIntf.pas',
  inLibGridPivoteCompraTipos in 'src\Lib\inLibGridPivoteCompraTipos.pas',
  inLibPivoteCompraCalculo in 'src\Lib\inLibPivoteCompraCalculo.pas',
  inLibPivoteCompraCorrespondencia in 'src\Lib\inLibPivoteCompraCorrespondencia.pas',
  inLibPivoteCompraEstadoEdicion in 'src\Lib\inLibPivoteCompraEstadoEdicion.pas',
  inLibPivoteCompraValidacion in 'src\Lib\inLibPivoteCompraValidacion.pas',
  inLibGridPivoteCompraPresentacion in 'src\Lib\inLibGridPivoteCompraPresentacion.pas',
  inLibGridPivoteCompraEdicion in 'src\Lib\inLibGridPivoteCompraEdicion.pas',
  UniDataGridPivoteCompraRepositorio in 'src\DataModules\UniDataGridPivoteCompraRepositorio.pas',
  inLibGridPivoteCompra in 'src\Lib\inLibGridPivoteCompra.pas',
  inLibGridPivoteVenta in 'src\Lib\inLibGridPivoteVenta.pas',
  inLibPivoteVentaCalculo in 'src\Lib\inLibPivoteVentaCalculo.pas',
  inLibPivoteVentaIntf in 'src\Lib\inLibPivoteVentaIntf.pas',
  inLibPivoteVentaComposicionIntf in 'src\Lib\inLibPivoteVentaComposicionIntf.pas',
  inLibPivoteVentaModelo in 'src\Lib\inLibPivoteVentaModelo.pas',
  inLibGridPivoteVentaVista in 'src\Lib\inLibGridPivoteVentaVista.pas',
  inLibGridPivoteVentaPresentacion in 'src\Lib\inLibGridPivoteVentaPresentacion.pas',
  UniDataPivoteVenta in 'src\DataModules\UniDataPivoteVenta.pas',
  inMtoModalFacturarAlbaranesFechas in 'src\Modals\inMtoModalFacturarAlbaranesFechas.pas' {frmModalFacturarAlbaranesFechas},
  inMtoCajaOperacionesHist in 'src\Caja\Forms\Consultas\inMtoCajaOperacionesHist.pas' {frmMtoCajaOperacionesHist},
  UniDataCajaOperacionesHist in 'src\Caja\DataModules\Consultas\UniDataCajaOperacionesHist.pas' {dmCajaOperacionesHist: TDataModule},
  inLibCajaArticulosOperacionIntf in 'src\Caja\Lib\Contratos\inLibCajaArticulosOperacionIntf.pas',
  UniDataCajaArticulosOperacionRepositorio in 'src\Caja\DataModules\Ventas\UniDataCajaArticulosOperacionRepositorio.pas',
  inLibCajaOperacionesHistPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibCajaOperacionesHistPersistenciaIntf.pas',
  UniDataCajaOperacionesHistRepositorio in 'src\Caja\DataModules\Consultas\UniDataCajaOperacionesHistRepositorio.pas',
  inMtoCajaArqueosHist in 'src\Caja\Forms\Arqueos\inMtoCajaArqueosHist.pas' {frmMtoCajaArqueosHist},
  UniDataCajaArqueosHist in 'src\Caja\DataModules\Arqueos\UniDataCajaArqueosHist.pas' {dmCajaArqueosHist: TDataModule},
  inMtoCajaPagosHist in 'src\Caja\Forms\Consultas\inMtoCajaPagosHist.pas' {frmMtoCajaPagosHist},
  UniDataCajaPagosHist in 'src\Caja\DataModules\Consultas\UniDataCajaPagosHist.pas' {dmCajaPagosHist: TDataModule},
  inMtoCajaValesHist in 'src\Caja\Forms\Consultas\inMtoCajaValesHist.pas' {frmMtoCajaValesHist},
  UniDataCajaValesHist in 'src\Caja\DataModules\Consultas\UniDataCajaValesHist.pas' {dmCajaValesHist: TDataModule},
  inMtoModalAddBlockBase in 'src\Modals\inMtoModalAddBlockBase.pas' {frmModalAddBlockBase},
  inMtoModalAddBlockInventario in 'src\Modals\inMtoModalAddBlockInventario.pas' {frmModalAddBlockInventario},
  inMtoModalAddBlockTarifa in 'src\Modals\inMtoModalAddBlockTarifa.pas' {frmModalAddBlockTarifa},
  inMtoModalAddBlockDocumentoTrabajo in 'src\Modals\inMtoModalAddBlockDocumentoTrabajo.pas' {frmModalAddBlockDocumentoTrabajo},
  inMtoModalCargarDocumentoTrabajo in 'src\Modals\inMtoModalCargarDocumentoTrabajo.pas' {frmModalCargarDocumentoTrabajo},
  inMtoModalEnviarDestino in 'src\Modals\inMtoModalEnviarDestino.pas' {frmModalEnviarDestino},
  inLibDBStructure in 'src\Lib\inLibDBStructure.pas',
  inLibBackupWorker in 'src\Lib\inLibBackupWorker.pas',
  inLibCopiasSeguridadIntf in 'src\Lib\inLibCopiasSeguridadIntf.pas',
  inLibCopiasSeguridadReglas in 'src\Lib\inLibCopiasSeguridadReglas.pas',
  inLibCopiasSeguridad in 'src\Lib\inLibCopiasSeguridad.pas',
  inLibOperacionesAplicacionIntf in 'src\Lib\inLibOperacionesAplicacionIntf.pas',
  inLibCoordinadorOperacionesAplicacion in 'src\Lib\inLibCoordinadorOperacionesAplicacion.pas',
  UniDataCopiasSeguridad in 'src\DataModules\UniDataCopiasSeguridad.pas',
  inMtoRestauracionCopiasVcl in 'src\Core\inMtoRestauracionCopiasVcl.pas',
  inLibRestauracionCopiasConexionIntf in 'src\Lib\inLibRestauracionCopiasConexionIntf.pas',
  inLibRestauracionCopiasConexion in 'src\Lib\inLibRestauracionCopiasConexion.pas',
  UniDataRestauracionCopiasConexion in 'src\DataModules\UniDataRestauracionCopiasConexion.pas',
  inMtoLogonRestauracionVcl in 'src\Core\inMtoLogonRestauracionVcl.pas',
  inLibFusionEfectosIntf in 'src\Lib\inLibFusionEfectosIntf.pas',
  inLibFusionEfectos in 'src\Lib\inLibFusionEfectos.pas',
  UniDataFusionEfectos in 'src\DataModules\UniDataFusionEfectos.pas',
  inMtoFusionEfectosVcl in 'src\Forms\inMtoFusionEfectosVcl.pas',
  inLibImportacionPedidosIntf in 'src\Lib\inLibImportacionPedidosIntf.pas',
  inLibImportacionPedidos in 'src\Lib\inLibImportacionPedidos.pas',
  inLibPedidosPrestaShopPortes in 'src\Lib\inLibPedidosPrestaShopPortes.pas',
  inLibPrestaShopPedidosAdaptador in 'src\Lib\inLibPrestaShopPedidosAdaptador.pas',
  UniDataImportacionPedidos in 'src\DataModules\UniDataImportacionPedidos.pas',
  inMtoImportacionPedidosVcl in 'src\Modals\inMtoImportacionPedidosVcl.pas',
  UniDataComprasSesiones in 'src\DataModules\UniDataComprasSesiones.pas' {dmComprasSesiones: TdmComprasSesiones},
  UniDataComprasSesionesRepositorio in 'src\DataModules\UniDataComprasSesionesRepositorio.pas',
  UniDataComprasSesionesMaterializacionRepositorio in 'src\DataModules\UniDataComprasSesionesMaterializacionRepositorio.pas',
  UniDataComprasSesionesOperaciones in 'src\DataModules\UniDataComprasSesionesOperaciones.pas',
  UniDataComprasSesionesRenumeracion in 'src\DataModules\UniDataComprasSesionesRenumeracion.pas',
  UniDataComprasSesionesAlbaranes in 'src\DataModules\UniDataComprasSesionesAlbaranes.pas',
  UniDataComprasSesionesColores in 'src\DataModules\UniDataComprasSesionesColores.pas',
  UniDataComprasSesionesArticulos in 'src\DataModules\UniDataComprasSesionesArticulos.pas',
  UniDataComprasSesionesTarifas in 'src\DataModules\UniDataComprasSesionesTarifas.pas',
  UniDataComprasSesionesPreciosLinea in 'src\DataModules\UniDataComprasSesionesPreciosLinea.pas',
  UniDataComprasSesionesComposicion in 'src\DataModules\UniDataComprasSesionesComposicion.pas',
  UniDataComprasSesionesLecturasComposicion in 'src\DataModules\UniDataComprasSesionesLecturasComposicion.pas',
  UniDataComprasSesionesDocumentosComun in 'src\DataModules\UniDataComprasSesionesDocumentosComun.pas',
  UniDataComprasSesionesEstado in 'src\DataModules\UniDataComprasSesionesEstado.pas',
  UniDataComprasSesionesMaterializar in 'src\DataModules\UniDataComprasSesionesMaterializar.pas',
  UniDataComprasSesionesPedidos in 'src\DataModules\UniDataComprasSesionesPedidos.pas',
  UniDataComprasSesionesReversion in 'src\DataModules\UniDataComprasSesionesReversion.pas',
  UniDataComprasSesionesVinculos in 'src\DataModules\UniDataComprasSesionesVinculos.pas',
  UniDataComprasSesionesUnidadTrabajo in 'src\DataModules\UniDataComprasSesionesUnidadTrabajo.pas',
  UniDataCatalogoSqlAplicacion in 'src\DataModules\UniDataCatalogoSqlAplicacion.pas',
  inMtoComprasPlantillas in 'src\Forms\inMtoComprasPlantillas.pas' {frmMtoComprasPlantillas},
  inMtoModalSesionMaterializar in 'src\Modals\inMtoModalSesionMaterializar.pas' {frmModalSesionMaterializar},
  inMtoModalSesionDuplicado in 'src\Modals\inMtoModalSesionDuplicado.pas' {frmModalSesionDuplicado},
  inMtoModalIncidencias in 'src\Modals\inMtoModalIncidencias.pas' {frmModalIncidencias},
  inMtoModalCrearAlbaranSesion in 'src\Modals\inMtoModalCrearAlbaranSesion.pas' {frmModalCrearAlbaranSesion},
  inLibComprasSesiones in 'src\Lib\inLibComprasSesiones.pas',
  inLibComprasSesionesIntf in 'src\Lib\inLibComprasSesionesIntf.pas',
  inLibComprasSesionesCreacion in 'src\Lib\inLibComprasSesionesCreacion.pas',
  inLibComprasSesionesCreacionDataSet in 'src\Lib\inLibComprasSesionesCreacionDataSet.pas',
  inLibComprasSesionesAplicacionIntf in 'src\Lib\inLibComprasSesionesAplicacionIntf.pas',
  inLibComprasSesionesAplicacion in 'src\Lib\inLibComprasSesionesAplicacion.pas',
  inLibComprasSesionesCodigoArticulo in 'src\Lib\inLibComprasSesionesCodigoArticulo.pas',
  inLibComprasSesionesMaterializacionIntf in 'src\Lib\inLibComprasSesionesMaterializacionIntf.pas',
  inLibComprasSesionesLecturasIntf in 'src\Lib\inLibComprasSesionesLecturasIntf.pas',
  inLibComprasSesionesReglas in 'src\Lib\inLibComprasSesionesReglas.pas',
  inLibComprasSesionesPreciosTalla in 'src\Lib\inLibComprasSesionesPreciosTalla.pas',
  inLibVariacionesRotulos in 'src\Lib\inLibVariacionesRotulos.pas',
  inLibEjesVariacion in 'src\Lib\inLibEjesVariacion.pas',
  inLibResolucionSku in 'src\Lib\inLibResolucionSku.pas',
  inLibPestanasEje in 'src\Lib\inLibPestanasEje.pas',
  inLibPestanasEjeVcl in 'src\Lib\inLibPestanasEjeVcl.pas',
  inLibCodigosSinBarra in 'src\Lib\inLibCodigosSinBarra.pas',
  inLibPedidoOcr in 'src\Lib\inLibPedidoOcr.pas',
  inLibArchivosPedidoSesion in 'src\Lib\inLibArchivosPedidoSesion.pas',
  inLibProcesoPedidoOcr in 'src\Lib\inLibProcesoPedidoOcr.pas',
  UniDataPedidoOcr in 'src\DataModules\UniDataPedidoOcr.pas',
  inLibGridTallasInline in 'src\Lib\inLibGridTallasInline.pas',
  inLibAvisoTallasHorizontalVcl in 'src\Lib\inLibAvisoTallasHorizontalVcl.pas',
  inLibEnterComoTabDesplegables in 'src\Lib\inLibEnterComoTabDesplegables.pas',
  inLibDesplegableRaton in 'src\Lib\inLibDesplegableRaton.pas',
  inLibSeparadorDecimalTeclado in 'src\Lib\inLibSeparadorDecimalTeclado.pas',
  inLibRedondeo in 'src\Lib\inLibRedondeo.pas',
  UniDataDecimalesArticulo in 'src\DataModules\UniDataDecimalesArticulo.pas',
  inLibInformeDocumentosProveedorTotales in 'src\Lib\inLibInformeDocumentosProveedorTotales.pas',
  inLibFormatoCantidadesInforme in 'src\Lib\inLibFormatoCantidadesInforme.pas',
  UniDataDescuentosVenta in 'src\DataModules\UniDataDescuentosVenta.pas',
  UniDataFacturasRecalculoTotales in 'src\DataModules\UniDataFacturasRecalculoTotales.pas',
  inLibColumnasDocumento in 'src\Lib\inLibColumnasDocumento.pas',
  inLibBusquedasCompra in 'src\Lib\inLibBusquedasCompra.pas',
  inLibValidacionDocumento in 'src\Lib\inLibValidacionDocumento.pas',
  inLibPresentacionDocumento in 'src\Lib\inLibPresentacionDocumento.pas',
  inLibComboProveedorDocumentoVcl in 'src\Lib\inLibComboProveedorDocumentoVcl.pas',
  inLibComprasSesionesMaterializar in 'src\Lib\inLibComprasSesionesMaterializar.pas',
  inLibAlbaranesCompraMovimientos in 'src\Lib\inLibAlbaranesCompraMovimientos.pas',
  inLibAlbaranesCompraMovimientosIntf in 'src\Lib\inLibAlbaranesCompraMovimientosIntf.pas',
  inLibDevolucionesCompraMovimientos in 'src\Lib\inLibDevolucionesCompraMovimientos.pas',
  inLibDevolucionesCompraMovimientosIntf in 'src\Lib\inLibDevolucionesCompraMovimientosIntf.pas',
  inLibContadorLineas in 'src\Lib\inLibContadorLineas.pas',
  UniDataContadorLineasRepositorio in 'src\DataModules\UniDataContadorLineasRepositorio.pas',
  inMtoModalAltaRapida in 'src\Modals\inMtoModalAltaRapida.pas' {frmMtoModalAltaRapida},
  inLibArticulosValidadorIntf in 'src\Lib\inLibArticulosValidadorIntf.pas',
  UniDataArticulosValidadorRepositorio in 'src\DataModules\UniDataArticulosValidadorRepositorio.pas',
  inLibArticulosResolverIntf in 'src\Lib\inLibArticulosResolverIntf.pas',
  UniDataTarifasPrecioSql in 'src\DataModules\UniDataTarifasPrecioSql.pas',
  UniDataArticulosResolverRepositorio in 'src\DataModules\UniDataArticulosResolverRepositorio.pas',
  inLibAplicacionArticuloCompraIntf in 'src\Lib\inLibAplicacionArticuloCompraIntf.pas',
  inLibAplicacionArticuloCompra in 'src\Lib\inLibAplicacionArticuloCompra.pas',
  UniDataAplicacionArticuloCompra in 'src\DataModules\UniDataAplicacionArticuloCompra.pas',
  UniDataDocsProveedorSql in 'src\DataModules\UniDataDocsProveedorSql.pas',
  UniDataProveedoresTexto in 'src\DataModules\UniDataProveedoresTexto.pas',
  UniDataDocsProveedor in 'src\DataModules\UniDataDocsProveedor.pas',
  inLibArticulosResolver in 'src\Lib\inLibArticulosResolver.pas',
  inMtoModalAddPreciosTar in 'src\Modals\inMtoModalAddPreciosTar.pas' {frmMtoModalAddPreciosTar},
  inMtoModalCalcularMargen in 'src\Modals\inMtoModalCalcularMargen.pas' {frmModalCalcularMargen},
  inLibArticulosAtributosIntf in 'src\Lib\inLibArticulosAtributosIntf.pas',
  UniDataArticulosAtributosRepositorio in 'src\DataModules\UniDataArticulosAtributosRepositorio.pas',
  inLibArticulosPropiedadesPersistenciaIntf in 'src\Lib\inLibArticulosPropiedadesPersistenciaIntf.pas',
  UniDataArticulosPropiedadesRepositorio in 'src\DataModules\UniDataArticulosPropiedadesRepositorio.pas',
  UniDataArticulosAtributosBasicosRepositorio in 'src\DataModules\UniDataArticulosAtributosBasicosRepositorio.pas',
  inLibAtributosPaleta in 'src\Lib\inLibAtributosPaleta.pas',
  inLibAtributosPaletaIntf in 'src\Lib\inLibAtributosPaletaIntf.pas',
  inMtoSelectorAtributoPaleta in 'src\Modals\inMtoSelectorAtributoPaleta.pas' {frmSelectorAtributoPaleta},
  UniDataAtributosPaletaRepositorio in 'src\DataModules\UniDataAtributosPaletaRepositorio.pas',
  inMtoModalScriptLog in 'src\Modals\inMtoModalScriptLog.pas' {frmMtoModalScriptLog},
  inLibPresta in 'src\Lib\inLibPresta.pas',
  inLibScanDateTime in 'src\Lib\inLibScanDateTime.pas',
  inMtoModalImportarPedidosPS in 'src\Modals\inMtoModalImportarPedidosPS.pas' {frmModalImportarPedidosPS},
  inLibPrestaImporter in 'src\Lib\inLibPrestaImporter.pas',
  inMtoModalSelFamilia in 'src\Modals\inMtoModalSelFamilia.pas' {frmModalSelFamilia},
  inLibFotosSesionPersistenciaIntf in 'src\Lib\inLibFotosSesionPersistenciaIntf.pas',
  inLibFotosPersistenciaIntf in 'src\Lib\inLibFotosPersistenciaIntf.pas',
  inLibFotosTipos in 'src\Lib\inLibFotosTipos.pas',
  inLibFotosConsulta in 'src\Lib\inLibFotosConsulta.pas',
  inLibFotosAlmacenamiento in 'src\Lib\inLibFotosAlmacenamiento.pas',
  inLibFotosEdicion in 'src\Lib\inLibFotosEdicion.pas',
  inLibFotosSesion in 'src\Lib\inLibFotosSesion.pas',
  inLibFotosPresentacion in 'src\Lib\inLibFotosPresentacion.pas',
  inLibEtiquetasImpresion in 'src\Lib\inLibEtiquetasImpresion.pas',
  UniDataEtiquetasDocumentosCompra in 'src\DataModules\UniDataEtiquetasDocumentosCompra.pas',
  UniDataFotosRepositorio in 'src\DataModules\UniDataFotosRepositorio.pas',
  UniDataFotosConsultaRepositorio in 'src\DataModules\UniDataFotosConsultaRepositorio.pas',
  UniDataFotosEdicionRepositorio in 'src\DataModules\UniDataFotosEdicionRepositorio.pas',
  UniDataFotosSesionRepositorio in 'src\DataModules\UniDataFotosSesionRepositorio.pas',
  inLibFotos in 'src\Lib\inLibFotos.pas',
  inLibFotosMiniaturasGridVcl in 'src\Lib\inLibFotosMiniaturasGridVcl.pas',
  inLibFotoMiniaturaMtoVcl in 'src\Lib\inLibFotoMiniaturaMtoVcl.pas',
  inLibCajaFotosOperacionGridVcl in 'src\Lib\inLibCajaFotosOperacionGridVcl.pas',
  inLibDocumentosTrabajo in 'src\Lib\inLibDocumentosTrabajo.pas',
  inLibDocumentosTrabajoEstados in 'src\Lib\inLibDocumentosTrabajoEstados.pas',
  inLibDocumentosTrabajoPresentacion in 'src\Lib\inLibDocumentosTrabajoPresentacion.pas',
  UniDataDocumentosTrabajoRepositorio in 'src\DataModules\UniDataDocumentosTrabajoRepositorio.pas',
  UniDataDocumentosTrabajoCargaOrigenSql in 'src\DataModules\UniDataDocumentosTrabajoCargaOrigenSql.pas',
  inLibImagen in 'src\Lib\inLibImagen.pas',
  inLibFotosNube in 'src\Lib\inLibFotosNube.pas',
  inMtoFotoArticulo in 'src\Forms\inMtoFotoArticulo.pas' {frmFotoArticulo},
  inMtoStockConsulta in 'src\Forms\inMtoStockConsulta.pas' {frmStockConsulta},
  inMtoStockConsultaEntradaVcl in 'src\Forms\inMtoStockConsultaEntradaVcl.pas',
  inMtoModalOperacionesCajaSku in 'src\Modals\inMtoModalOperacionesCajaSku.pas' {frmModalOperacionesCajaSku},
  inMtoModalMovimientosSku in 'src\Modals\inMtoModalMovimientosSku.pas' {frmModalMovimientosSku},
  inMtoModalFotoArticulo in 'src\Modals\inMtoModalFotoArticulo.pas',
  inMtoModalFiltroArt in 'src\Modals\inMtoModalFiltroArt.pas',
  inLibPrecargaComprasIntf in 'src\Lib\inLibPrecargaComprasIntf.pas',
  inLibPrecargaMantenimientos in 'src\Lib\inLibPrecargaMantenimientos.pas',
  inLibPrecargaCompras in 'src\Lib\inLibPrecargaCompras.pas',
  UniDataPrecargaCompras in 'src\DataModules\UniDataPrecargaCompras.pas',
  inMtoModalFiltroCompras in 'src\Modals\inMtoModalFiltroCompras.pas',
  inMtoComprasSesiones in 'src\Forms\inMtoComprasSesiones.pas' {frmMtoComprasSesiones},
  inMtoComprasSesionesMaterializacionVcl in 'src\Forms\inMtoComprasSesionesMaterializacionVcl.pas',
  UniDataTarifasCambios in 'src\DataModules\UniDataTarifasCambios.pas' {dmTarifasCambios: TdmTarifasCambios},
  UniDataTarifasCambiosPeriodos in 'src\DataModules\UniDataTarifasCambiosPeriodos.pas',
  UniDataTarifasTramos in 'src\DataModules\UniDataTarifasTramos.pas',
  inMtoModalCargarSesionTarifa in 'src\Modals\inMtoModalCargarSesionTarifa.pas' {frmModalCargarSesionTarifa},
  inLibCalculoSesionTarifa in 'src\Lib\inLibCalculoSesionTarifa.pas',
  inLibCalculoVenta in 'src\Lib\inLibCalculoVenta.pas',
  inLibPropuestaVentaExcel in 'src\Lib\inLibPropuestaVentaExcel.pas',
  UniDataCalculoVenta in 'src\DataModules\UniDataCalculoVenta.pas',
  UniDataPropuestaSesionVenta in 'src\DataModules\UniDataPropuestaSesionVenta.pas',
  inMtoCalculoVenta in 'src\Forms\inMtoCalculoVenta.pas',
  inMtoTarifasCambios in 'src\Forms\inMtoTarifasCambios.pas' {frmMtoTarifasCambios},
  inMtoCajaOpePresentacionVcl in 'src\Caja\Forms\Ventas\inMtoCajaOpePresentacionVcl.pas',
  inLibCajaOpePresentacion in 'src\Caja\Lib\Ventas\inLibCajaOpePresentacion.pas',
  inLibCajaOpePresentacionIntf in 'src\Caja\Lib\Contratos\inLibCajaOpePresentacionIntf.pas',
  inLibSelectorAtributoLinea in 'src\Lib\inLibSelectorAtributoLinea.pas',
  UniDataArticulosPresentacionRepositorio in 'src\DataModules\UniDataArticulosPresentacionRepositorio.pas',
  UniDataFacturasListado in 'src\DataModules\UniDataFacturasListado.pas',
  UniDataInventariosBusquedas in 'src\DataModules\UniDataInventariosBusquedas.pas',
  inMtoArticulosPresentacionAtributos in 'src\Forms\inMtoArticulosPresentacionAtributos.pas',
  inMtoArticulosPresentacionFiltros in 'src\Forms\inMtoArticulosPresentacionFiltros.pas',
  inMtoArticulosPresentacionStock in 'src\Forms\inMtoArticulosPresentacionStock.pas',
  inMtoArticulosPresentacionTarifas in 'src\Forms\inMtoArticulosPresentacionTarifas.pas',
  inMtoComprasSesionesPresentacionCopiaLineas in 'src\Forms\inMtoComprasSesionesPresentacionCopiaLineas.pas',
  inMtoComprasSesionesPresentacionPestanas in 'src\Forms\inMtoComprasSesionesPresentacionPestanas.pas',
  inMtoComprasSesionesPresentacionFotos in 'src\Forms\inMtoComprasSesionesPresentacionFotos.pas',
  inMtoComprasSesionesPresentacionImportacionOcr in 'src\Forms\inMtoComprasSesionesPresentacionImportacionOcr.pas',
  inMtoComprasSesionesPresentacionMaterializacion in 'src\Forms\inMtoComprasSesionesPresentacionMaterializacion.pas',
  inMtoComprasSesionesPresentacionModelo in 'src\Forms\inMtoComprasSesionesPresentacionModelo.pas',
  inMtoComprasSesionesPresentacionNavegacion in 'src\Forms\inMtoComprasSesionesPresentacionNavegacion.pas',
  inMtoComprasSesionesPresentacionPedidoOriginal in 'src\Forms\inMtoComprasSesionesPresentacionPedidoOriginal.pas',
  inMtoComprasSesionesPresentacionPlanificador in 'src\Forms\inMtoComprasSesionesPresentacionPlanificador.pas',
  inMtoComprasSesionesPresentacionProveedor in 'src\Forms\inMtoComprasSesionesPresentacionProveedor.pas',
  inMtoComprasSesionesPresentacionTallas in 'src\Forms\inMtoComprasSesionesPresentacionTallas.pas',
  inMtoFacturasPresentadorCabeceraVcl in 'src\Forms\inMtoFacturasPresentadorCabeceraVcl.pas',
  inMtoFacturasPresentadorLineasVcl in 'src\Forms\inMtoFacturasPresentadorLineasVcl.pas',
  inMtoEnvioVentaCajaVcl in 'src\Forms\inMtoEnvioVentaCajaVcl.pas',
  inMtoInventariosPresentacionBusquedas in 'src\Forms\inMtoInventariosPresentacionBusquedas.pas',
  inMtoInventariosPresentacionColumnas in 'src\Forms\inMtoInventariosPresentacionColumnas.pas',
  inMtoInventariosPresentacionEntrada in 'src\Forms\inMtoInventariosPresentacionEntrada.pas',
  inMtoGenPresentacionFiltrosVcl in 'src\Forms\inMtoGenPresentacionFiltrosVcl.pas',
  inMtoGenPresentacionPerfilesVcl in 'src\Forms\inMtoGenPresentacionPerfilesVcl.pas',
  inMtoStockConsultaPresentacionArticuloVcl in 'src\Forms\inMtoStockConsultaPresentacionArticuloVcl.pas',
  inMtoStockConsultaPresentacionComposicion in 'src\Forms\inMtoStockConsultaPresentacionComposicion.pas',
  inMtoStockConsultaPresentacionFiltrosVcl in 'src\Forms\inMtoStockConsultaPresentacionFiltrosVcl.pas',
  inMtoStockConsultaPresentacionFotosVcl in 'src\Forms\inMtoStockConsultaPresentacionFotosVcl.pas',
  inMtoStockConsultaPresentacionPivoteVcl in 'src\Forms\inMtoStockConsultaPresentacionPivoteVcl.pas',
  inLibArticulosPresentacion in 'src\Lib\inLibArticulosPresentacion.pas',
  inLibArticulosPresentacionIntf in 'src\Lib\inLibArticulosPresentacionIntf.pas',
  inLibComprasSesionesPresentacion in 'src\Lib\inLibComprasSesionesPresentacion.pas',
  inLibComprasSesionesPresentacionIntf in 'src\Lib\inLibComprasSesionesPresentacionIntf.pas',
  inLibFacturasPresentadorCabecera in 'src\Lib\inLibFacturasPresentadorCabecera.pas',
  inLibFacturasPresentadorDetalle in 'src\Lib\inLibFacturasPresentadorDetalle.pas',
  inLibFacturasPresentadorListado in 'src\Lib\inLibFacturasPresentadorListado.pas',
  inLibInventariosPresentacion in 'src\Lib\inLibInventariosPresentacion.pas',
  inLibInventariosPresentacionIntf in 'src\Lib\inLibInventariosPresentacionIntf.pas',
  inLibMargenVinculadas in 'src\Lib\inLibMargenVinculadas.pas',
  inLibInventariosRevalorizacion in 'src\Lib\inLibInventariosRevalorizacion.pas',
  inLibInformeSimulacionValoracion in 'src\Lib\inLibInformeSimulacionValoracion.pas',
  inLibInformeSimulacionValoracionExcel in 'src\Lib\inLibInformeSimulacionValoracionExcel.pas',
  inLibStockConsultaPresentacionCoincidencias in 'src\Lib\inLibStockConsultaPresentacionCoincidencias.pas',
  inLibStockConsultaPresentacionEstados in 'src\Lib\inLibStockConsultaPresentacionEstados.pas',
  inLibStockConsultaPresentacionFotos in 'src\Lib\inLibStockConsultaPresentacionFotos.pas',
  inLibStockConsultaPresentacionHistorial in 'src\Lib\inLibStockConsultaPresentacionHistorial.pas',
  inLibStockConsultaPresentacionPivote in 'src\Lib\inLibStockConsultaPresentacionPivote.pas',
  inLibStockConsultaPresentacionPropiedades in 'src\Lib\inLibStockConsultaPresentacionPropiedades.pas',
  inLibStockConsultaPresentacionVista in 'src\Lib\inLibStockConsultaPresentacionVista.pas',
  inLibPrincipalCertificadosIntf in 'src\Lib\inLibPrincipalCertificadosIntf.pas',
  UniDataPrincipalCertificadosRepositorio in 'src\DataModules\UniDataPrincipalCertificadosRepositorio.pas',
  UniDataComprasSesionesPresentacionRepositorio in 'src\DataModules\UniDataComprasSesionesPresentacionRepositorio.pas',
  UniDataCajaStockRepositorio in 'src\Caja\DataModules\Ventas\UniDataCajaStockRepositorio.pas',
  UniDataGenerarTicketCajaRepositorio in 'src\Caja\DataModules\Ventas\UniDataGenerarTicketCajaRepositorio.pas',
  inLibCajaStockPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibCajaStockPersistenciaIntf.pas',
  inLibGenerarTicketCajaPersistenciaIntf in 'src\Caja\Lib\Contratos\inLibGenerarTicketCajaPersistenciaIntf.pas',
  UniDataAlmacenesEmpresaRepositorio in 'src\DataModules\UniDataAlmacenesEmpresaRepositorio.pas',
  UniDataArticulosCodigosBarrasRepositorio in 'src\DataModules\UniDataArticulosCodigosBarrasRepositorio.pas',
  UniDataBackupRepositorio in 'src\DataModules\UniDataBackupRepositorio.pas',
  UniDataBusquedasCompraRepositorio in 'src\DataModules\UniDataBusquedasCompraRepositorio.pas',
  UniDataColumnasDocumentoRepositorio in 'src\DataModules\UniDataColumnasDocumentoRepositorio.pas',
  UniDataEjesVariacion in 'src\DataModules\UniDataEjesVariacion.pas',
  UniDataResolucionSku in 'src\DataModules\UniDataResolucionSku.pas',
  UniDataCodigosBarrasLote in 'src\DataModules\UniDataCodigosBarrasLote.pas',
  UniDataConfigCamposRepositorio in 'src\DataModules\UniDataConfigCamposRepositorio.pas',
  UniDataCorreoTicketsRepositorio in 'src\DataModules\UniDataCorreoTicketsRepositorio.pas',
  UniDataDatasetsRepositorio in 'src\DataModules\UniDataDatasetsRepositorio.pas',
  UniDataDBStructureRepositorio in 'src\DataModules\UniDataDBStructureRepositorio.pas',
  UniDataDestinoFacturaRepositorio in 'src\DataModules\UniDataDestinoFacturaRepositorio.pas',
  UniDataFormatoDocumentoRepositorio in 'src\DataModules\UniDataFormatoDocumentoRepositorio.pas',
  UniDataGridArticulosRepositorio in 'src\DataModules\UniDataGridArticulosRepositorio.pas',
  UniDataGuiasGridRepositorio in 'src\DataModules\UniDataGuiasGridRepositorio.pas',
  UniDataImpuestosRepositorio in 'src\DataModules\UniDataImpuestosRepositorio.pas',
  UniDataInventarioNubeRepositorio in 'src\DataModules\UniDataInventarioNubeRepositorio.pas',
  UniDataLicenciaAplicacionRepositorio in 'src\DataModules\UniDataLicenciaAplicacionRepositorio.pas',
  UniDataPerfilesMtoRepositorio in 'src\DataModules\UniDataPerfilesMtoRepositorio.pas',
  UniDataPermisosRepositorio in 'src\DataModules\UniDataPermisosRepositorio.pas',
  UniDataRegistroPantallasRepositorio in 'src\DataModules\UniDataRegistroPantallasRepositorio.pas',
  UniDataSepaRemesasVentaRepositorio in 'src\DataModules\UniDataSepaRemesasVentaRepositorio.pas',
  UniDataSepaRemesasCompraRepositorio in 'src\DataModules\UniDataSepaRemesasCompraRepositorio.pas',
  UniDataTraduccionesDescargaRepositorio in 'src\DataModules\UniDataTraduccionesDescargaRepositorio.pas',
  UniDataTraduccionesRepositorio in 'src\DataModules\UniDataTraduccionesRepositorio.pas',
  UniDataUnidadesMedidaRepositorio in 'src\DataModules\UniDataUnidadesMedidaRepositorio.pas',
  UniDataValidacionDocumentoRepositorio in 'src\DataModules\UniDataValidacionDocumentoRepositorio.pas',
  UniDataValoresAutomaticosRepositorio in 'src\DataModules\UniDataValoresAutomaticosRepositorio.pas',
  UniDataVendedoresRepositorio in 'src\DataModules\UniDataVendedoresRepositorio.pas',
  inLibAlmacenesEmpresaPersistenciaIntf in 'src\Lib\inLibAlmacenesEmpresaPersistenciaIntf.pas',
  inLibArticulosCodigosBarrasPersistenciaIntf in 'src\Lib\inLibArticulosCodigosBarrasPersistenciaIntf.pas',
  inLibBackupPersistenciaIntf in 'src\Lib\inLibBackupPersistenciaIntf.pas',
  inLibBusquedasCompraPersistenciaIntf in 'src\Lib\inLibBusquedasCompraPersistenciaIntf.pas',
  inLibColumnasDocumentoLecturasIntf in 'src\Lib\inLibColumnasDocumentoLecturasIntf.pas',
  inLibConfigCamposPersistenciaIntf in 'src\Lib\inLibConfigCamposPersistenciaIntf.pas',
  inLibCorreoTicketsLecturasIntf in 'src\Lib\inLibCorreoTicketsLecturasIntf.pas',
  inLibDatasetsPersistenciaIntf in 'src\Lib\inLibDatasetsPersistenciaIntf.pas',
  inLibDBStructurePersistenciaIntf in 'src\Lib\inLibDBStructurePersistenciaIntf.pas',
  inLibDestinoFacturaPersistenciaIntf in 'src\Lib\inLibDestinoFacturaPersistenciaIntf.pas',
  inLibFormatoDocumentoLecturasIntf in 'src\Lib\inLibFormatoDocumentoLecturasIntf.pas',
  inLibGridArticulosBusqueda in 'src\Lib\inLibGridArticulosBusqueda.pas',
  inLibGridArticulosPersistenciaIntf in 'src\Lib\inLibGridArticulosPersistenciaIntf.pas',
  inLibGuiasGridPersistenciaIntf in 'src\Lib\inLibGuiasGridPersistenciaIntf.pas',
  inLibImpuestosLecturasIntf in 'src\Lib\inLibImpuestosLecturasIntf.pas',
  inLibInventarioNubePersistenciaIntf in 'src\Lib\inLibInventarioNubePersistenciaIntf.pas',
  inLibLicenciaAplicacionPersistenciaIntf in 'src\Lib\inLibLicenciaAplicacionPersistenciaIntf.pas',
  inLibPerfilesMtoPersistenciaIntf in 'src\Lib\inLibPerfilesMtoPersistenciaIntf.pas',
  inLibPermisosPersistenciaIntf in 'src\Lib\inLibPermisosPersistenciaIntf.pas',
  inLibRegistroPantallasPersistenciaIntf in 'src\Lib\inLibRegistroPantallasPersistenciaIntf.pas',
  inLibSepaRemesasVentaLecturasIntf in 'src\Lib\inLibSepaRemesasVentaLecturasIntf.pas',
  inLibSepaRemesasCompraLecturasIntf in 'src\Lib\inLibSepaRemesasCompraLecturasIntf.pas',
  inLibTraduccionesDescargaPersistenciaIntf in 'src\Lib\inLibTraduccionesDescargaPersistenciaIntf.pas',
  inLibTraduccionesPersistenciaIntf in 'src\Lib\inLibTraduccionesPersistenciaIntf.pas',
  inLibCacheCatalogoTraducciones in 'src\Lib\inLibCacheCatalogoTraducciones.pas',
  inLibUnidadesMedidaPersistenciaIntf in 'src\Lib\inLibUnidadesMedidaPersistenciaIntf.pas',
  inLibValidacionDocumentoLecturasIntf in 'src\Lib\inLibValidacionDocumentoLecturasIntf.pas',
  inLibValoresAutomaticosPersistenciaIntf in 'src\Lib\inLibValoresAutomaticosPersistenciaIntf.pas',
  inLibFacturasProformaIntf in 'src\Caja\Lib\Contratos\inLibFacturasProformaIntf.pas',
  inLibFacturasProforma in 'src\Caja\Lib\Proformas\inLibFacturasProforma.pas',
  inLibFacturasProformaValoracion in 'src\Caja\Lib\Proformas\inLibFacturasProformaValoracion.pas',
  inLibTraspasosVendidos in 'src\Caja\Lib\Traspasos\inLibTraspasosVendidos.pas',
  inLibClienteTraspasosEmpresa in 'src\Lib\inLibClienteTraspasosEmpresa.pas',
  UniDataClienteTraspasosEmpresaRepositorio in 'src\DataModules\UniDataClienteTraspasosEmpresaRepositorio.pas',
  UniDataFacturaRecibidaInterna in 'src\DataModules\UniDataFacturaRecibidaInterna.pas',
  UniDataEfectosCompraGeneracion in 'src\DataModules\UniDataEfectosCompraGeneracion.pas',
  UniDataSaldoEmpresas in 'src\Caja\DataModules\Proformas\UniDataSaldoEmpresas.pas',
  UniDataFacturasProformaRepositorio in 'src\Caja\DataModules\Proformas\UniDataFacturasProformaRepositorio.pas',
  UniDataFacturasProforma in 'src\Caja\DataModules\Proformas\UniDataFacturasProforma.pas' {dmFacturasProforma: TdmFacturasProforma},
  inMtoFacturasProforma in 'src\Caja\Forms\Proformas\inMtoFacturasProforma.pas' {frmMtoFacturasProforma},
  UniDataInformeFacturasProforma in 'src\Caja\DataModules\Proformas\UniDataInformeFacturasProforma.pas' {dmInformeFacturasProforma: TdmInformeFacturasProforma},
  inMtoModalImpFacturasProforma in 'src\Caja\Modals\Proformas\inMtoModalImpFacturasProforma.pas' {frmPrintFacturasProforma},
  inMtoCajaOpeBusquedaVcl in 'src\Caja\Forms\Ventas\inMtoCajaOpeBusquedaVcl.pas',
  inMtoCajaOpeEntradaVcl in 'src\Caja\Forms\Ventas\inMtoCajaOpeEntradaVcl.pas',
  inMtoCajaEditorAtributosVcl in 'src\Caja\Forms\Ventas\inMtoCajaEditorAtributosVcl.pas',
  inMtoCajaOpeVentanaVcl in 'src\Caja\Forms\Ventas\inMtoCajaOpeVentanaVcl.pas',
  inLibCuentaClientesInforme in 'src\Lib\inLibCuentaClientesInforme.pas',
  inLibCajaDepositos in 'src\Caja\Lib\Ventas\inLibCajaDepositos.pas',
  inMtoPedidosPresentacionArticuloVcl in 'src\Forms\inMtoPedidosPresentacionArticuloVcl.pas',
  inLibTicketRecordatorio in 'src\Lib\inLibTicketRecordatorio.pas',
  inLibVerifactuDesgloseFiscal in 'src\verifactu\inLibVerifactuDesgloseFiscal.pas',
  inLibMenuIconos in 'src\Lib\inLibMenuIconos.pas',
  inLibMenuBarraIconos in 'src\Lib\inLibMenuBarraIconos.pas',
  inLibCajaEstiloVcl in 'src\Lib\inLibCajaEstiloVcl.pas',
  inLibPosicionFormulario in 'src\Lib\inLibPosicionFormulario.pas',
  inLibResplandorBordesVcl in 'src\Lib\inLibResplandorBordesVcl.pas',
  inLibCierreBotonXVcl in 'src\Lib\inLibCierreBotonXVcl.pas',
  inLibRejillaCabecerasVcl in 'src\Lib\inLibRejillaCabecerasVcl.pas',
  inLibReagpVcl in 'src\Lib\inLibReagpVcl.pas',
  inLibEstadoColasIntf in 'src\Lib\inLibEstadoColasIntf.pas',
  inLibEstadoColas in 'src\Lib\inLibEstadoColas.pas',
  UniDataEstadoColas in 'src\DataModules\UniDataEstadoColas.pas',
  inLibIndicadoresColasVcl in 'src\Lib\inLibIndicadoresColasVcl.pas',
  inLibAjusteBarraEstadoVcl in 'src\Lib\inLibAjusteBarraEstadoVcl.pas',
  inLibVentanaBarraTareas in 'src\Lib\inLibVentanaBarraTareas.pas',
  inLibInspectorSkin in 'src\Lib\inLibInspectorSkin.pas',
  inLibEditorCodigoSkin in 'src\Lib\inLibEditorCodigoSkin.pas',
  inLibTemaAplicacion in 'src\Lib\inLibTemaAplicacion.pas',
  inLibMsgProcesosAuxiliaresBBDD in 'src\Lib\inLibMsgProcesosAuxiliaresBBDD.pas',
  inLibCajaMenuTarjetaVcl in 'src\Lib\inLibCajaMenuTarjetaVcl.pas',
  inLibCajaMenuMaquetaVcl in 'src\Lib\inLibCajaMenuMaquetaVcl.pas',
  inLibMeteorologiaCajaIntf in 'src\Lib\inLibMeteorologiaCajaIntf.pas',
  inLibMsgMeteorologiaCaja in 'src\Lib\inLibMsgMeteorologiaCaja.pas',
  inLibMeteorologiaCajaHttp in 'src\Lib\inLibMeteorologiaCajaHttp.pas',
  inLibMeteorologiaCajaTarea in 'src\Lib\inLibMeteorologiaCajaTarea.pas',
  inLibMeteorologiaCajaVcl in 'src\Lib\inLibMeteorologiaCajaVcl.pas',
  UniDataMeteorologiaCaja in 'src\DataModules\UniDataMeteorologiaCaja.pas',
  inMtoModalMeteorologiaCaja in 'src\Modals\inMtoModalMeteorologiaCaja.pas',
  inMtoModalObservacionesCaja in 'src\Modals\inMtoModalObservacionesCaja.pas',
  inLibDistribucionTiendasIntf in 'src\Lib\inLibDistribucionTiendasIntf.pas',
  inLibDistribucionTiendas in 'src\Lib\inLibDistribucionTiendas.pas',
  inLibMsgDistribucionTiendas in 'src\Lib\inLibMsgDistribucionTiendas.pas',
  UniDataNumeracionDocumentos in 'src\DataModules\UniDataNumeracionDocumentos.pas',
  UniDataDistribucionTiendasRepositorio in 'src\DataModules\UniDataDistribucionTiendasRepositorio.pas',
  UniDataPropuestasTraspasoConfirmador in 'src\Caja\DataModules\Traspasos\UniDataPropuestasTraspasoConfirmador.pas',
  inLibInformePropuestasTraspaso in 'src\Lib\inLibInformePropuestasTraspaso.pas',
  inMtoModalImpHojaRutaTransito in
    'src\Modals\inMtoModalImpHojaRutaTransito.pas',
  inMtoModalImpPropuestasTraspaso in 'src\Modals\inMtoModalImpPropuestasTraspaso.pas' {frmPrintPropuestasTraspaso},
  inMtoModalRepartoAutomatico in 'src\Modals\inMtoModalRepartoAutomatico.pas' {frmModalRepartoAutomatico},
  inMtoModalDistribucionTiendas in 'src\Modals\inMtoModalDistribucionTiendas.pas' {frmModalDistribucionTiendas},
  UniDataDistribucionTiendasComposicion in 'src\Caja\DataModules\Traspasos\UniDataDistribucionTiendasComposicion.pas',
  UniDataDistribucionTiendas in 'src\Caja\DataModules\Traspasos\UniDataDistribucionTiendas.pas' {dmDistribucionTiendas: TDataModule},
  inMtoModalPrioridadesDistribucion in 'src\Modals\inMtoModalPrioridadesDistribucion.pas' {frmModalPrioridadesDistribucion},
  inMtoModalSeleccionPropuestaTraspaso in 'src\Caja\Modals\Traspasos\inMtoModalSeleccionPropuestaTraspaso.pas' {frmModalSeleccionPropuestaTraspaso},
  inMtoDistribucionTiendas in 'src\Caja\Forms\Traspasos\inMtoDistribucionTiendas.pas' {frmMtoDistribucionTiendas},
  UniDataCargasTransito in 'src\Caja\DataModules\Traspasos\UniDataCargasTransito.pas' {dmCargasTransito: TDataModule},
  inMtoCargasTransito in 'src\Caja\Forms\Traspasos\inMtoCargasTransito.pas' {frmMtoCargasTransito},
  inLibGarantias in 'src\Lib\inLibGarantias.pas',
  inLibGarantiasResguardo in 'src\Lib\inLibGarantiasResguardo.pas',
  inLibTicketTextoFR in 'src\Lib\inLibTicketTextoFR.pas',
  inLibReparacionesPlantillas in 'src\Lib\inLibReparacionesPlantillas.pas',
  inMtoModalImpReparacion in 'src\Modals\inMtoModalImpReparacion.pas',
  inLibReparacionesDiseno in 'src\Lib\inLibReparacionesDiseno.pas',
  inLibMsgGarantias in 'src\Lib\inLibMsgGarantias.pas',
  UniDataGarantiasReclamaciones in 'src\DataModules\UniDataGarantiasReclamaciones.pas' {dmGarantiasReclamaciones: TDataModule},
  inMtoGarantiasReclamaciones in 'src\Forms\inMtoGarantiasReclamaciones.pas' {frmMtoGarantiasReclamaciones},
  inLibMsgListasRegalos in 'src\Lib\inLibMsgListasRegalos.pas',
  inLibListasRegalos in 'src\Lib\inLibListasRegalos.pas',
  inLibListasRegalosPrestaShop in 'src\Lib\inLibListasRegalosPrestaShop.pas',
  inLibListasRegalosSincronizacion in 'src\Lib\inLibListasRegalosSincronizacion.pas',
  UniDataListasRegalosSincronizacion in 'src\DataModules\UniDataListasRegalosSincronizacion.pas',
  UniDataListasRegalos in 'src\DataModules\UniDataListasRegalos.pas' {dmListasRegalos: TDataModule},
  inMtoListasRegalos in 'src\Forms\inMtoListasRegalos.pas' {frmMtoListasRegalos},
  inLibReparacionesDocumentos in 'src\Lib\inLibReparacionesDocumentos.pas',
  inLibReparacionesCircuito in 'src\Lib\inLibReparacionesCircuito.pas',
  inLibMsgReparacionesCircuito in 'src\Lib\inLibMsgReparacionesCircuito.pas',
  UniDataReparacionesCircuitoBase in 'src\DataModules\UniDataReparacionesCircuitoBase.pas',
  UniDataReparacionesCobertura in 'src\DataModules\UniDataReparacionesCobertura.pas',
  UniDataReparacionesTiempos in 'src\DataModules\UniDataReparacionesTiempos.pas',
  UniDataReparacionesMateriales in 'src\DataModules\UniDataReparacionesMateriales.pas',
  UniDataReparacionesCircuitoPantalla in 'src\DataModules\UniDataReparacionesCircuitoPantalla.pas',
  inMtoModalDatosOrden in 'src\Modals\inMtoModalDatosOrden.pas',
  inMtoReparacionesCircuitoVcl in 'src\Forms\inMtoReparacionesCircuitoVcl.pas',
  UniDataReparacionesDocumentoMemoria in 'src\DataModules\UniDataReparacionesDocumentoMemoria.pas',
  UniDataReparacionesImputaciones in 'src\DataModules\UniDataReparacionesImputaciones.pas',
  UniDataReparacionesCrearAlbaran in 'src\DataModules\UniDataReparacionesCrearAlbaran.pas',
  UniDataReparacionesEntregas in 'src\DataModules\UniDataReparacionesEntregas.pas',
  UniDataReparacionesProteccion in 'src\DataModules\UniDataReparacionesProteccion.pas',
  UniDataReparacionesCierreEconomico in 'src\DataModules\UniDataReparacionesCierreEconomico.pas',
  UniDataReparacionesAlbaranes in 'src\DataModules\UniDataReparacionesAlbaranes.pas',
  inLibReparacionesPagadores in 'src\Lib\inLibReparacionesPagadores.pas',
  UniDataReparacionesPantalla in 'src\DataModules\UniDataReparacionesPantalla.pas',
  inMtoModalReparacion in 'src\Modals\inMtoModalReparacion.pas',
  inMtoModalLineaReparacion in 'src\Modals\inMtoModalLineaReparacion.pas',
  inMtoGarantiasReparacionesVcl in 'src\Forms\inMtoGarantiasReparacionesVcl.pas',
  inLibMsgReparaciones in 'src\Lib\inLibMsgReparaciones.pas',
  inLibReparaciones in 'src\Lib\inLibReparaciones.pas',
  inLibReparacionesIntf in 'src\Lib\inLibReparacionesIntf.pas',
  UniDataReparacionesRepositorio in 'src\DataModules\UniDataReparacionesRepositorio.pas',
  inLibMsgLotesConsultas in 'src\Lib\inLibMsgLotesConsultas.pas',
  UniDataLotesConsultas in 'src\DataModules\UniDataLotesConsultas.pas' {dmLotesConsultas: TDataModule},
  UniDataUbicacionSesion in 'src\DataModules\UniDataUbicacionSesion.pas',
  inMtoLotesCaducidades in 'src\Forms\inMtoLotesCaducidades.pas' {frmMtoLotesCaducidades},
  UniDataBuscarSerie in 'src\DataModules\UniDataBuscarSerie.pas' {dmBuscarSerie: TDataModule},
  inMtoBuscarSerie in 'src\Forms\inMtoBuscarSerie.pas' {frmMtoBuscarSerie},
  inLibEtiquetasLotes in 'src\Lib\inLibEtiquetasLotes.pas',
  inMtoModalImpCaducidades in 'src\Modals\inMtoModalImpCaducidades.pas' {frmPrintCaducidades},
  inLibRecuentoSkuNormalizacion in 'src\Lib\inLibRecuentoSkuNormalizacion.pas',
  UniDataResolutorSkuRecuento in 'src\DataModules\UniDataResolutorSkuRecuento.pas',
  inLibTraspasoRecuentoApp in 'src\Caja\Lib\Traspasos\inLibTraspasoRecuentoApp.pas';

{$R *.res}
{$R fondo.res}
{$R IconosMenu.res}
{$R 'build\consultoria\PestanaIA.res'}
{$IFDEF WIN64}
{$R 'build\ssh\Win64\ViraCashSsh.res'}
{$ELSE}
{$R 'build\ssh\Win32\ViraCashSsh.res'}
{$ENDIF}

function CrearContextoSesionInicial(
  const AFabricaConexiones: IFabricaConexionesUniDAC;
  const ARegistroLog: IRegistroLog;
  AForzarCredenciales: Boolean;
  const ARutaRestauracionAdministrativa, ARutaIni: string;
  out AContextoSesion: IContextoSesionAplicacion;
  out AResultadoLicencia: TResultadoLicenciaAplicacion;
  out AAccesoAutomatico: Boolean;
  var AInicioIA: TInicioPuestoIA): Boolean;
var
  frmLogon: TfrmLogon;
  AutoLoginCorrecto: Boolean;
  ResultadoInicioSesion: TResultadoInicioSesion;
begin
  Result := False;
  AAccesoAutomatico := False;
  AContextoSesion := nil;
  AResultadoLicencia :=
    TResultadoLicenciaAplicacion.CrearNoComprobada;
  frmLogon := TfrmLogon.Create(
    Application,
    AFabricaConexiones,
    ARegistroLog, ARutaIni);
  try
    frmLogon.AparecerDelante := AForzarCredenciales;
    if ARutaRestauracionAdministrativa <> '' then
    begin
      frmLogon.PrepararRestauracionAdministrativa(
        ARutaRestauracionAdministrativa);
    end;
    if not frmLogon.DebeCerrarAplicacion then
    begin
      AutoLoginCorrecto := False;
      if EsPuestoIA then
      begin
        frmLogon.edtUser.Text := AInicioIA.Usuario;
        frmLogon.edtPass.Text := AInicioIA.Clave;
        AInicioIA.Clave := '';
        AutoLoginCorrecto := frmLogon.EjecutarAutenticacionAutomatica;
        frmLogon.edtPass.Clear;
      end
      else if (not AForzarCredenciales) and
         (ARutaRestauracionAdministrativa = '') and
         frmLogon.IsInitializeAuto then
      begin
        AutoLoginCorrecto :=
          frmLogon.EjecutarAutenticacionAutomatica;
      end;
      if not EsPuestoIA and not AutoLoginCorrecto and
         not frmLogon.DebeCerrarAplicacion then
        frmLogon.ShowModal;
      ResultadoInicioSesion := frmLogon.ResultadoInicioSesion;
      if ResultadoInicioSesion.Autenticado then
      begin
        // Puerta común al acceso manual y automático, antes de crear la
        // principal o activar servicios que trabajan contra la base.
        if frmLogon.ValidarIntegridadArranque then
        begin
          AAccesoAutomatico := AutoLoginCorrecto;
          AResultadoLicencia := frmLogon.ResultadoLicencia;
          AContextoSesion := TContextoSesionAplicacion.Create(
            ResultadoInicioSesion.Identidad,
            ResultadoInicioSesion.Ubicacion);
          if not EsPuestoIA and not AForzarCredenciales and
            FileExists(ExtractFilePath(ParamStr(0)) + 'ViraCashIA.exe') then
            AInicioIA.Clave := frmLogon.edtPass.Text;
          Result := True;
        end
        else
          System.ExitCode := 1;
      end;
    end;
  finally
    frmLogon.Free;
  end;
end;

procedure CerrarLogAplicacionSeguro(
  var ARegistroLog: IRegistroLog);
begin
  try
    ARegistroLog := nil;
    inLibLog.LiberarLog;
  except
  end;
end;

begin
  var InicioIA: TInicioPuestoIA;
  var ContextoSesionInicial: IContextoSesionAplicacion;
  var FabricaConexiones: IFabricaConexionesUniDAC;
  var GestorContextoCierre: IGestorContextoSesion;
  var Principal: TfrmMtoPrincipal;
  var RutaIniSesion: string;
  var AccesoAutomatico: Boolean;
  var RegistroLogAplicacion: IRegistroLog;
  var RutaRestauracionAdministrativa: string;
  var ResultadoLicenciaInicial: TResultadoLicenciaAplicacion;
  var EsModoComandoCopiaSeguridad: Boolean;
  var EsModoComandoImprimirFacturas: Boolean;
  var EsModoComandoRecalculosStock: Boolean;
  var CodigoSalidaComandoAyuda: Cardinal;
  var CodigoSalidaComandoCopia: Cardinal;
  var CodigoSalidaComandoImpresion: Cardinal;
  var CodigoSalidaComandoRecalculosStock: Cardinal;
  if EsPuestoIA and not InicioIA.Recibir then
    ExitProcess(2);
  // Un lanzamiento sin perfil desde el escritorio recupera la sesión
  // abierta antes de intentar conectar con el INI predeterminado.
  if (ParamCount = 0) and
    SameFileName(RutaIniAplicacion(GetUserFolder), GetUserFolder +
      ChangeFileExt(ExtractFileName(ParamStr(0)), '.ini')) and
    ActivarSesionConPerfil(MarcaSesionViraCash(ParamStr(0), GetUserFolder)) then
    ExitProcess(0);
  // Instancia lanzada con permisos de administrador solo para
  // sustituir los ejecutables: hace su trabajo y termina.
  ProcesarArranqueSustitucionElevada;
  // Instancia elevada que solo registra las tareas de los servicios
  // off line: hace su trabajo y termina.
  ProcesarArranqueServiciosOffLineElevado;
  if EsProcesoComandoAyuda then
  begin
    CodigoSalidaComandoAyuda := EjecutarProcesoComandoAyuda;
    ExitProcess(CodigoSalidaComandoAyuda);
  end;
  EsModoComandoCopiaSeguridad :=
    EsProcesoComandoCopiaSeguridad;
  EsModoComandoImprimirFacturas :=
    EsProcesoComandoImprimirFacturas;
  EsModoComandoRecalculosStock :=
    EsProcesoComandoRecalculosStock;
  RutaRestauracionAdministrativa := ObtenerValorConmutador(
    ObtenerParametrosLineaComandos,
    'restaurar');
  if not EsPuestoIA and (not EsModoComandoCopiaSeguridad) and
     (not EsModoComandoImprimirFacturas) and
     (not EsModoComandoRecalculosStock) then
  begin
    ProcesarArranqueActualizacionSoporte;
  end;
//  {$IFDEF DEBUG}
//      ReportMemoryLeaksOnShutdown := True;
//  {$ENDIF}
  try
    // Tracking de excepciones con JCL: rellena E.StackTrace al lanzar
    // cualquier excepcion. AppException en inMtoPrincipal ya vuelca el
    // detalle (incluido el stack) al log y al modal del usuario.
    Include(JclStackTrackingOptions, stStack);
    Include(JclStackTrackingOptions, stStaticModuleList);
    JclStartExceptionTracking;
    ActivarBusquedaSinAcentos;
    Application.Initialize;
    Application.DefaultFont.Name := NombreFuenteInterfaz;
    Application.DefaultFont.Height := -15;
    Screen.MenuFont.Name := NombreFuenteInterfaz;
    Screen.MenuFont.Size := 11;
    ConfigurarLecturasAtributosPaleta(LecturasAtributosPaleta);
    ConfigurarSelectorAtributoPaleta(
      CrearSelectorAtributoPaletaVcl);
    Application.MainFormOnTaskbar := True;
    Application.Title := 'ViraCash';
    // FZ-ISSUE-1325: lanzado minimizado u oculto, los avisos y el login
    // del arranque tienen que verse igual.
    if not EsPuestoIA then
      PrepararVentanaAplicacionArranque(Application.Handle,
        Application.Title);
    RegistroLogAplicacion := CrearRegistroLog;
  // FZ-ISSUE-1322: «vcash.exe archivo.ini» con un perfil que no existe no
  // cae en otro: avisa con la ruta y sale sin conectar.
  if PerfilLineaOrdenesInexistente(GetUserFolder, RutaIniSesion) then
  begin
    RegistroLogAplicacion.RegistrarError(Format(
      SErrorPerfilArranqueInexistente, [RutaIniSesion]));
    if not (EsModoComandoCopiaSeguridad or
            EsModoComandoImprimirFacturas or
            EsModoComandoRecalculosStock) then
      ShowMessage_fza(
        Format(SErrorPerfilArranqueInexistente, [RutaIniSesion]));
    CerrarLogAplicacionSeguro(RegistroLogAplicacion);
    ExitProcess(2);
  end;
  if EsModoComandoCopiaSeguridad then
  begin
    FabricaConexiones :=
      CrearFabricaConexionesAplicacionUniDAC(GetUserFolder);
    CodigoSalidaComandoCopia :=
      EjecutarProcesoComandoCopiaSeguridad(
        FabricaConexiones,
        RegistroLogAplicacion);
    try
      RegistroLogAplicacion := nil;
      inLibLog.LiberarLog;
    except
    end;
    ExitProcess(CodigoSalidaComandoCopia);
  end;
  if EsModoComandoRecalculosStock then
  begin
    FabricaConexiones :=
      CrearFabricaConexionesAplicacionUniDAC(GetUserFolder);
    CodigoSalidaComandoRecalculosStock :=
      EjecutarProcesoComandoRecalculosStock(
        FabricaConexiones,
        RegistroLogAplicacion);
    CerrarLogAplicacionSeguro(RegistroLogAplicacion);
    ExitProcess(CodigoSalidaComandoRecalculosStock);
  end;
  if EsModoComandoImprimirFacturas then
  begin
    CodigoSalidaComandoImpresion :=
      ValidarSintaxisProcesoComandoImprimirFacturas(
        RegistroLogAplicacion);
    if CodigoSalidaComandoImpresion <> 0 then
    begin
      CerrarLogAplicacionSeguro(RegistroLogAplicacion);
      ExitProcess(CodigoSalidaComandoImpresion);
    end;
  end;
  // FZ-ISSUE-1322: con varios perfiles y ninguno decidido, se pregunta.
  if not EsPuestoIA and not EsModoComandoImprimirFacturas and
     not ElegirPerfilArranque(GetUserFolder, ParamStr(0)) then
  begin
    RegistroLogAplicacion.RegistrarInformacion(
      'Arranque cancelado en el selector de perfil');
    CerrarLogAplicacionSeguro(RegistroLogAplicacion);
    ExitProcess(0);
  end;
  RutaIniSesion := RutaPerfilConexionAplicacion(GetUserFolder);
  RegistroLogAplicacion.RegistrarInformacion(Format(
    'Arranque PID %d, perfil INI: %s', [GetCurrentProcessId, RutaIniSesion]));
  FabricaConexiones := CrearFabricaConexionesUniDAC(
    CargarConfiguracionConexionIni(RutaIniSesion), RutaIniSesion);
  try
    if CrearContextoSesionInicial(
      FabricaConexiones,
      RegistroLogAplicacion,
      EsModoComandoImprimirFacturas,
      RutaRestauracionAdministrativa, RutaIniSesion,
      ContextoSesionInicial,
      ResultadoLicenciaInicial, AccesoAutomatico, InicioIA) then
    begin
    // Fuente global para toda la aplicacion
    Application.DefaultFont.Name   := NombreFuenteInterfaz;
    Application.DefaultFont.Height := -15;
    Screen.MenuFont.Name := NombreFuenteInterfaz;
    Screen.MenuFont.Size := 11;
    // La interfaz propia de FastReport (vista preliminar,
    // dialogos y disenador) trae 'Tahoma' fija en sus DFM.
    TFuenteFastReport.Activar(NombreFuenteInterfaz);
    Application.CreateForm(TfrmMtoPrincipal, Principal);
  Principal.AsignarRegistroLog(RegistroLogAplicacion);
    Principal.InicializarAplicacion(
      FabricaConexiones,
      ContextoSesionInicial,
      ResultadoLicenciaInicial, RutaIniSesion, AccesoAutomatico);
    Principal.AsignarServiciosVisuales(
      CrearBusquedaVisualMto,
      CrearDistribuidorTallasVisualMto(
        Principal.CrearRepositorioDistribuidorVisual),
      CrearSolicitudPermisoLayoutMto,
      CrearPreviewTicketMto(
        CrearEnvioCorreoTicket(
          Principal,
          function(const AEmpresa: string): string
          begin
            Result := CrearCorreoTicketsLecturas(
              Principal.ConexionPrincipal).NombreEmpresa(AEmpresa);
          end), Principal.PerfilesLectura, Principal.ParametrosCaja,
        function: IRepositorioFormatosImpresion
        begin
          Result := CrearServiciosPersistenciaImpresionUniDAC(
            Principal.ConexionPrincipal).Formatos;
        end, Principal.ContextoSesion, Principal.ParametrosApp),
      CrearProveedorPreviewExcelMto);
    if EsModoComandoImprimirFacturas then
    begin
      try
        CodigoSalidaComandoImpresion :=
          EjecutarProcesoComandoImprimirFacturas(
            Principal,
            Principal.ConexionPrincipal,
            ContextoSesionInicial,
            Principal.ParametrosApp,
            Principal.Permisos,
            RegistroLogAplicacion);
      finally
        if Supports(
          ContextoSesionInicial,
          IGestorContextoSesion,
          GestorContextoCierre
        ) then
        begin
          GestorContextoCierre.MarcarCierreAplicacion;
        end;
        TVerifactuCola.DetenerHilo;
      end;
      try
        RegistroLogAplicacion.RegistrarInformacion(
          'Salida del proceso /imprimirfacturas');
      except
      end;
      CerrarLogAplicacionSeguro(RegistroLogAplicacion);
      ExitProcess(CodigoSalidaComandoImpresion);
    end;
    try
      Principal.IniciarAsistente(InicioIA.Clave, InicioIA.Ambito);
    finally
      InicioIA.Clave := '';
    end;
    // Diagnóstico: con /teststack se encola una excepción de prueba
    // para verificar JCL stack trace + AppException + log + modal.
  if FindCmdLineSwitch('teststack', True) then
    TThread.ForceQueue(
      nil,
      TThreadProcedure(
      procedure
      begin
        inLibDiag.ProbarStackTrace;
      end));
    // A partir de aqui los modales pertenecen a la ventana que los
    // abre, no siempre a la principal: asi los que se abren desde el
    // menu de Caja se minimizan y se ordenan con ella. Se activa
    // despues del arranque para no tocar el login ni la presentacion
    // inicial, que son ventanas de primer nivel mientras no existe la
    // principal. Ojo: ShowModal recrea el manejador de ventana de los
    // formularios que siguen en pmNone.
    Application.ModalPopupMode := pmAuto;
    try
      Application.Run;
    finally
      if Supports(
        ContextoSesionInicial,
        IGestorContextoSesion,
        GestorContextoCierre
      ) then
        GestorContextoCierre.MarcarCierreAplicacion;
      // Principal ya puede estar liberado por FormClose (caFree).
      TVerifactuCola.DetenerHilo;
    end;
    // Salida garantizada del proceso. Una tarea huerfana bloqueada contra
    // MySQL deja colgada la finalizacion de System.Threading (espera a sus
    // workers) y el exe se queda en memoria sin ventanas (visto 14/07/26).
    // Se cierra el log de forma explicita (su finalization ya no correra)
    // y se termina el proceso sin ejecutar las finalizaciones restantes.
    RegistroLogAplicacion.RegistrarInformacion('Salida del proceso');
    RegistroLogAplicacion := nil;
    inLibLog.LiberarLog;
      ExitProcess(0);
    end;
    if EsModoComandoImprimirFacturas then
    begin
      CodigoSalidaComandoImpresion :=
        FinalizarProcesoComandoImprimirFacturasSinSesion(
          RegistroLogAplicacion);
      CerrarLogAplicacionSeguro(RegistroLogAplicacion);
      ExitProcess(CodigoSalidaComandoImpresion);
    end;
  except
    on E: Exception do
    begin
      if not EsModoComandoImprimirFacturas then
        raise;
      try
        if Supports(
          ContextoSesionInicial,
          IGestorContextoSesion,
          GestorContextoCierre
        ) then
        begin
          GestorContextoCierre.MarcarCierreAplicacion;
        end;
        TVerifactuCola.DetenerHilo;
      except
      end;
      CodigoSalidaComandoImpresion :=
        FinalizarProcesoComandoImprimirFacturasConError(
          RegistroLogAplicacion,
          E.ClassName + ': ' + E.Message);
      CerrarLogAplicacionSeguro(RegistroLogAplicacion);
      ExitProcess(CodigoSalidaComandoImpresion);
    end;
    end;
  except
    on E: Exception do
    begin
      if not EsModoComandoImprimirFacturas then
        raise;
      CodigoSalidaComandoImpresion :=
        FinalizarProcesoComandoImprimirFacturasConError(
          RegistroLogAplicacion,
          E.ClassName + ': ' + E.Message);
      CerrarLogAplicacionSeguro(RegistroLogAplicacion);
      ExitProcess(CodigoSalidaComandoImpresion);
    end;
  end;
  // Si el login o la integridad impiden el arranque, no se entra en
  // Application.Run ni en su cierre garantizado. Las tareas usadas por
  // el actualizador pueden bloquear la finalizacion de System.Threading.
  // El login y sus conexiones ya se han liberado al llegar aqui.
  CerrarLogAplicacionSeguro(RegistroLogAplicacion);
  ExitProcess(Cardinal(System.ExitCode));
end.
