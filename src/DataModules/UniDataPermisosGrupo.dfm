inherited dmPermisosGrupo: TdmPermisosGrupo
  Height = 200
  Width = 400
  inherited unqryTablaG: TUniQuery
    CachedUpdates = True
    KeyFields = 'USUARIO_GRUPO_PERM;CODIGO_PERM'
    BeforePost = unqryTablaGBeforePost
    SQL.Strings = (
      'SELECT * FROM fza_permisos'
      ' ORDER BY USUARIO_GRUPO_PERM, CODIGO_PERM')
  end
end
