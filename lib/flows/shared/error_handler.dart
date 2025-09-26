/// Utility class for converting technical errors to user-friendly messages
class ErrorHandler {
  /// Converts technical error messages to user-friendly French messages
  static String getUserFriendlyErrorMessage(dynamic error) {
    String errorString = error.toString().toLowerCase();
    
    // Network/Connection errors
    if (errorString.contains('connection timeout') || 
        errorString.contains('connect timeout') ||
        errorString.contains('receive timeout') ||
        errorString.contains('send timeout') ||
        errorString.contains('dioexception') ||
        errorString.contains('socketexception') ||
        errorString.contains('handshake exception') ||
        errorString.contains('network is unreachable') ||
        errorString.contains('no internet connection') ||
        errorString.contains('connection refused') ||
        errorString.contains('connection reset') ||
        errorString.contains('connection aborted')) {
      return 'Erreur réseau. Vérifiez votre connexion internet et réessayez.';
    }
    
    // Server errors
    if (errorString.contains('500') || errorString.contains('internal server error')) {
      return 'Erreur du serveur. Veuillez réessayer plus tard.';
    }
    
    if (errorString.contains('503') || errorString.contains('service unavailable')) {
      return 'Service temporairement indisponible. Veuillez réessayer plus tard.';
    }
    
    if (errorString.contains('502') || errorString.contains('bad gateway')) {
      return 'Erreur de connexion au serveur. Veuillez réessayer.';
    }
    
    if (errorString.contains('504') || errorString.contains('gateway timeout')) {
      return 'Le serveur met trop de temps à répondre. Veuillez réessayer.';
    }
    
    // Authentication errors
    if (errorString.contains('401') || errorString.contains('unauthorized')) {
      return 'Erreur d\'authentification. Veuillez vérifier vos identifiants.';
    }
    
    if (errorString.contains('403') || errorString.contains('forbidden')) {
      return 'Accès non autorisé. Contactez le support.';
    }
    
    // Client errors
    if (errorString.contains('400') || errorString.contains('bad request')) {
      return 'Requête invalide. Veuillez réessayer.';
    }
    
    if (errorString.contains('404') || errorString.contains('not found')) {
      return 'Service non trouvé. Contactez le support.';
    }
    
    if (errorString.contains('429') || errorString.contains('too many requests')) {
      return 'Trop de tentatives. Veuillez attendre avant de réessayer.';
    }
    
    // Generic fallback
    return 'Une erreur est survenue. Veuillez réessayer.';
  }
}
