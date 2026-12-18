object MastWebModule: TMastWebModule
  OnCreate = WebModuleCreate
  Actions = <
    item
      MethodType = mtGet
      Name = 'actInicio'
      PathInfo = '/'
      OnAction = actInicioAction
    end
    item
      MethodType = mtGet
      Name = 'actLogin'
      PathInfo = '/login'
      OnAction = actLoginAction
    end
    item
      MethodType = mtGet
      Name = 'actClientes'
      PathInfo = '/clientes'
      OnAction = actClientesAction
    end
    item
      MethodType = mtGet
      Name = 'actClientesNovoGet'
      PathInfo = '/clientes/novo'
      OnAction = actClientesNovoGetAction
    end
    item
      MethodType = mtPost
      Name = 'actClientesNovoPost'
      PathInfo = '/clientes/novo'
      OnAction = actClientesNovoPostAction
    end
    item
      MethodType = mtGet
      Name = 'actClientesEditarGet'
      PathInfo = '/clientes/editar'
      OnAction = actClientesEditarGetAction
    end
    item
      MethodType = mtPost
      Name = 'actClientesEditarPost'
      PathInfo = '/clientes/editar'
      OnAction = actClientesEditarPostAction
    end
    item
      MethodType = mtGet
      Name = 'actPedidos'
      PathInfo = '/pedidos'
      OnAction = actPedidosAction
    end
    item
      MethodType = mtGet
      Name = 'actPedidosVer'
      PathInfo = '/pedidos/ver'
      OnAction = actPedidosVerAction
    end
    item
      Default = True
      Name = 'actNaoEncontrado'
      OnAction = actNaoEncontradoAction
    end>
  BeforeDispatch = WebModuleBeforeDispatch
  OnException = WebModuleException
  Height = 320
  Width = 420
  object WebSessionManager: TWebSessionManager
    OnIdStored = WebSessionManagerIdStored
    Left = 56
    Top = 32
  end
  object WebFormsAuthenticator: TWebFormsAuthenticator
    LoginURL = '/login'
    FailedURL = '/login?erro=1'
    HomeURL = '/'
    LogoutURL = '/logout'
    OnAuthenticate = WebFormsAuthenticatorAuthenticate
    Left = 56
    Top = 96
  end
  object WebAuthorizer: TWebAuthorizer
    Zones = <
      item
        PathInfo = '/static/*'
        Kind = zkFree
      end>
    Left = 56
    Top = 160
  end
  object WebStencilsEngine: TWebStencilsEngine
    OnError = WebStencilsEngineError
    Left = 224
    Top = 32
  end
  object WebFileDispatcher: TWebFileDispatcher
    WebFileExtensions = <
      item
        MimeType = 'text/css'
        Extensions = 'css'
      end
      item
        MimeType = 'application/javascript'
        Extensions = 'js'
      end>
    WebDirectories = <
      item
        DirectoryAction = dirInclude
        DirectoryMask = '*'
      end>
    VirtualPath = '/static'
    Left = 224
    Top = 96
  end
end
