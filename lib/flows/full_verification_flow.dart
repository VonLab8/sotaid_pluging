import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import '../sotaid_plugin.dart';
import 'shared/custom_camera_widget.dart';
import 'shared/face_capture_widget.dart';
import 'shared/powered_by_widget.dart';
import 'shared/document_choice_widget.dart';

class FullVerificationFlow extends StatefulWidget {
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;
  final String? initialDocumentType;
  final String? initialCountryCode;
  final SotaIdPlugin plugin;

  const FullVerificationFlow({
    Key? key,
    this.onVerificationComplete,
    this.onError,
    this.initialDocumentType,
    this.initialCountryCode,
    required this.plugin,
  }) : super(key: key);

  @override
  State<FullVerificationFlow> createState() => _FullVerificationFlowState();
}

class _FullVerificationFlowState extends State<FullVerificationFlow> {
  late final SotaIdPlugin _plugin;

  int _page = 0; // 0 consent, 1 select, 2 instructions, 3 face, 4 result
  bool _acceptFaceRecording = false;
  bool _acceptPrivacyPolicy = false;
  bool _isLoading = false;
  String? _errorMessage;

  List<Country> _countries = [];
  Country? _selectedCountry;
  String? _selectedDocumentType;
  String _currentDocSide = 'front';

  VerificationSession? _session;
  VerificationResponse? _finalResponse;

  late TextEditingController _countrySearchController;

  @override
  void initState() {
    super.initState();
    _countrySearchController = TextEditingController();
    _plugin = widget.plugin;
    // Token is expected to be provided via SotaIdPlugin.initialize() by the host app
    _loadCountries();
    
    // Set initial values if provided
    if (widget.initialDocumentType != null) {
      _selectedDocumentType = widget.initialDocumentType;
    }
    if (widget.initialCountryCode != null) {
      // We'll set the country after loading countries
    }
    

  }

  @override
  void dispose() {
    _countrySearchController.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      _countries = await _plugin.getCountries();
      
      // Set initial country if provided
      if (widget.initialCountryCode != null) {
        _selectedCountry = _countries.firstWhere(
          (country) => country.code == widget.initialCountryCode,
          orElse: () => _countries.first,
        );
      }
      
      setState(() {
        _isLoading = false;
      });
      
      // If both initial document type and country code are provided, create session after countries are loaded
      if (widget.initialDocumentType != null && widget.initialCountryCode != null) {
        await _createSessionForInitialValues();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
      widget.onError?.call(e.toString());
    }
  }

  Future<void> _createSessionForInitialValues() async {
    setState(() => _isLoading = true);
    try {
      _session = await _plugin.createVerificationSession(verificationType: VerificationType.id);
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
      widget.onError?.call('Failed to create verification session: $e');
    }
  }

  void _handleVerificationResponse(VerificationResponse response) {
    if (response.status == 'requires_back') {
      setState(() {
        _currentDocSide = 'back';
        _page = 2; // back to instructions
      });
      return;
    }
    if (response.status == 'requires_face') {
      setState(() {
        _page = 3; // go to face capture
      });
      return;
    }
    // Any terminal status
    setState(() {
      _finalResponse = response;
      _page = 4;
    });
    if (response.status == 'verified') {
      Navigator.of(context).pop();
    }
    widget.onVerificationComplete?.call(response);
  }

  void _previousPage() {
    if (_page > 0) {
      setState(() {
        _page--;
      });
    }
  }

  Future<void> _createSessionAndProceed() async {
    setState(() => _isLoading = true);
    try {
      _session = await _plugin.createVerificationSession(verificationType: VerificationType.id);
      setState(() => _isLoading = false);
      if (_session != null) {
        // Check if we should show NFC option
        if (_shouldShowNfcOption()) {
          _showDocumentChoice();
        } else {
          setState(() => _page = 2); // Go to instructions
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
      widget.onError?.call('Failed to create verification session: $e');
    }
  }

  bool _shouldShowNfcOption() {
    // Only show NFC option for ID card or passport on Android
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    final isNfcDocument = _selectedDocumentType == 'id_card' || _selectedDocumentType == 'passport';
    final shouldShow = isAndroid && isNfcDocument;
    
    // Additional platform detection methods for debugging
    final platform = Theme.of(context).platform;
    final platformName = platform.toString();
    
    print('🔍 _shouldShowNfcOption Debug:');
    print('  - Platform: $platformName');
    print('  - isAndroid: $isAndroid');
    print('  - Document Type: ${_selectedDocumentType}');
    print('  - isNfcDocument: $isNfcDocument');
    print('  - shouldShow: $shouldShow');
    
    return shouldShow;
  }

  void _showDocumentChoice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DocumentChoiceWidget(
          documentType: _selectedDocumentType!,
          countryCode: _selectedCountry!.code,
          countryName: _selectedCountry!.name,
          plugin: _plugin, // Pass the plugin instance that already has the token
          onVerificationComplete: widget.onVerificationComplete,
          onError: widget.onError,
        ),
      ),
    );
  }

  String _getFlagUrl(String flagUrl, String countryCode) {
    // Use public flag API instead of authenticated SotaBoost flags
    return 'https://flagsapi.com/$countryCode/flat/64.png';
  }

  IconData _getDocumentIcon(String documentType) {
    switch (documentType.toLowerCase()) {
      case 'passport':
        return Icons.flight_takeoff;
      case 'id_card':
      case 'national_id':
        return Icons.credit_card;
      case 'driving_license':
        return Icons.directions_car;
      case 'residence_permit':
        return Icons.home;
      default:
        return Icons.description;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _page == 0) {
      return _buildLoading('Initialisation de la vérification...');
    }
    if (_errorMessage != null) {
      return _buildError(_errorMessage!);
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: true,
        child: _buildPage(),
      ),
    );
  }

  Widget _buildPage() {
    switch (_page) {
      case 0:
        // If initial values are provided, skip consent and go directly to document capture
        if (widget.initialDocumentType != null && widget.initialCountryCode != null) {
          return _buildInstructions();
        }
        return _buildConsent();
      case 1:
        return _buildCountryAndDocumentSelectionPage();
      case 2:
        return _buildInstructions();
      case 3:
        return _buildFace();
      case 4:
        return _buildResult();
      default:
        return _buildConsent();
    }
  }

Widget _buildConsent() {
  final bottomPadding = MediaQuery.of(context).padding.bottom;

  return SafeArea(
    child: SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with logos
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // SotaBoost logo
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      'S',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                // SotaID logo
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.fingerprint,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Title
          Text(
            'SotaBoost utilise SotaID pour vérifier votre identité',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 30),

          // Information sections (no Expanded — will size naturally and scroll if needed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Process description
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Pour vérifier votre identité, vous allez devoir prendre une photo d'une pièce d'identité puis filmer votre visage.",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Data Access & Privacy
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'SotaBoost aura accès aux informations que vous soumettez, ainsi qu\'à votre état de vérification, et pourra utiliser vos informations dans le respect de sa politique de confidentialité.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // SotaID Verification
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_outlined,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Vous allez effectuer votre vérification d\'identité via SotaID qui se chargera de vérifier la cohérence entre la vidéo que vous aurez prise et votre pièce d\'identité.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: 24),

          // Checkboxes
          Material(
            color: Colors.transparent,
            child: Column(
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: _acceptFaceRecording,
                      onChanged: (value) {
                        setState(() {
                          _acceptFaceRecording = value ?? false;
                        });
                      },
                    ),
                    Expanded(
                      child: Text(
                        'J\'accepte que mon visage soit filmé afin de vérifier à distance mon identité',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Checkbox(
                      value: _acceptPrivacyPolicy,
                      onChanged: (value) {
                        setState(() {
                          _acceptPrivacyPolicy = value ?? false;
                        });
                      },
                    ),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                          ),
                          children: [
                            TextSpan(text: 'J\'ai lu et j\'accepte la '),
                            TextSpan(
                              text: 'politique de confidentialité',
                              style: TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            TextSpan(text: ' et les '),
                            TextSpan(
                              text: 'conditions générales d\'utilisations',
                              style: TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 30),

          // Buttons
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_acceptFaceRecording && _acceptPrivacyPolicy)
                      ? () {
                          setState(() => _page = 1);
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text('Accepter et continuer'),
                ),
              ),
              SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    'Non, ne pas vérifier',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ),
              SizedBox(height: 16),
              PoweredBySotaBoost(),
            ],
          ),
        ],
      ),
    ),
  );
}

  // Page 1: Country and Document Type Selection
  Widget _buildCountryAndDocumentSelectionPage() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with back button
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.black),
                onPressed: _previousPage,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Votre pièce d\'identité',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Pièce d\'identité original à fournir à l\'étape suivante.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
            
          SizedBox(height: 40),
            
          // Country Selection
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pays émetteur',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 8),
              Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButton2<Country>(
                  isExpanded: true,
                  underline: SizedBox.shrink(),
                  hint: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sélectionnez un pays',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  items: _countries.map((Country country) {
                    return DropdownMenuItem<Country>(
                      value: country,
                      child: Row(
                        children: [
                          // Country flag with error handling
                          Container(
                            width: 24,
                            height: 16,
                            margin: EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: Colors.grey.shade200,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                                                              child: Image.network(
                                  _getFlagUrl('', country.code),
                                  fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  // Fallback to country code if flag fails to load
                                  return Container(
                                    width: 24,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                    child: Center(
                                      child: Text(
                                        country.code,
                                        style: TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              country.name,
                              style: TextStyle(fontSize: 16),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  value: _selectedCountry,
                  onChanged: (Country? value) {
                    setState(() {
                      _selectedCountry = value;
                      _selectedDocumentType = null; // Reset document type when country changes
                    });
                  },
                  iconStyleData: IconStyleData(
                    icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade600),
                  ),
                  dropdownSearchData: DropdownSearchData(
                    searchController: _countrySearchController,
                    searchInnerWidgetHeight: 50,
                    searchInnerWidget: Container(
                      height: 50,
                      padding: const EdgeInsets.only(
                        top: 8,
                        bottom: 4,
                        right: 8,
                        left: 8,
                      ),
                      child: TextFormField(
                        expands: true,
                        maxLines: null,
                        controller: _countrySearchController,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          hintText: 'Rechercher un pays...',
                          hintStyle: TextStyle(fontSize: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    searchMatchFn: (item, searchValue) {
                      return item.value!.name.toLowerCase().contains(searchValue.toLowerCase());
                    },
                  ),
                ),
              ),
            ],
          ),
            
          SizedBox(height: 24),
            
          // Document Type Selection
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Type de document',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 8),
              Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButton<String>(
                  isExpanded: true,
                  underline: SizedBox.shrink(),
                  hint: Row(
                    children: [
                      Icon(
                        Icons.credit_card_outlined,
                        size: 20,
                        color: Colors.grey.shade400,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sélectionnez un type de document',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  items: (_selectedCountry?.documents ?? []).map((DocumentType docType) {
                    return DropdownMenuItem<String>(
                      value: docType.value,
                      child: Row(
                        children: [
                          Icon(
                            _getDocumentIcon(docType.value),
                            size: 20,
                            color: Colors.grey.shade600,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              docType.name,
                              style: TextStyle(fontSize: 16),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  value: _selectedDocumentType,
                  onChanged: (String? value) {
                    setState(() {
                      _selectedDocumentType = value;
                    });
                  },
                  icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade600),
                ),
              ),
            ],
          ),
            
          Spacer(),
            
          // Action Buttons
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_selectedCountry != null && _selectedDocumentType != null) ? _createSessionAndProceed : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading 
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        'Poursuivre la vérification',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                ),
              ),
              SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Non, ne pas vérifier',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              SizedBox(height: 16),
              PoweredBySotaBoost(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    return Column(children: [
      Container(
        height: 250,
        color: Color(0xFFFF6B9D),
        child: Column(
          children: [
            Row(children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.white), 
                onPressed: () {
                  // If initial values are provided, go back to previous screen (document choice)
                  if (widget.initialDocumentType != null && widget.initialCountryCode != null) {
                    Navigator.of(context).pop();
                  } else {
                    setState(() => _page = 1);
                  }
                }
              ),
              Text('Retour', style: TextStyle(color: Colors.white)),
            ]),
                      //Picture of phone
          Image.network('https://sotaid.com/img/verify/Animation%20-%201734805965260.gif', width: 100, height: 100),
          ],
        ),
      ),
      Expanded(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(_currentDocSide == 'back' ? "Prendre en photo le verso de votre pièce d'identité" : "Prendre en photo le recto de votre pièce d'identité", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
            SizedBox(height: 16),
            _inst(Icons.visibility_off, 'Ne cacher pas de zones visibles avec les doigts.'),
            SizedBox(height: 8),
            _inst(Icons.wb_sunny_outlined, 'Eviter les endroits trop sombres ou lumineux.'),
            SizedBox(height: 8),
            _inst(Icons.center_focus_strong, 'Garder votre document au centre du cadre jaune.'),
            _inst(Icons.wifi, 'Avoir un bon réseau.'),
            Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final dynamic result = await Navigator.of(context).push<dynamic>(
                    MaterialPageRoute(
                      builder: (_) => CustomCameraWidget(
                        documentSide: _currentDocSide,
                        plugin: _plugin,
                        session: _session,
                        documentType: _selectedDocumentType,
                        countryCode: _selectedCountry?.code,
                        onVerificationComplete: widget.onVerificationComplete,
                        onError: widget.onError,
                      ),
                    ),
                  );
                  if (result is VerificationResponse) {
                    _handleVerificationResponse(result);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, padding: EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                child: Text(_currentDocSide == 'back' ? 'Continuer' : 'Commencer'),
              ),
            ),
            SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Non, ne pas vérifier', style: TextStyle(color: Colors.grey.shade600, decoration: TextDecoration.underline))),
            SizedBox(height: 16),
            Center(child: PoweredBySotaBoost()),
          ]),
        ),
      ),
    ]);
  }

  Widget _inst(IconData icon, String text) {
    return Row(children: [
      Container(width: 28, height: 28, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(14)), child: Icon(icon, size: 16, color: Colors.grey.shade600)),
      SizedBox(width: 10),
      Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.3))),
    ]);
  }

  Widget _buildFace() {
    if (_session == null) {
      return Center(child: Text('Session manquante'));
    }
    return FaceCaptureWidget(
      session: _session!,
      plugin: _plugin,
      onFaceCaptured: (file, response) {
        _handleVerificationResponse(response);
      },
      onPrevious: () => setState(() => _page = 2),
      onNext: () => setState(() => _page = 4),
    );
  }

  Widget _buildResult() {
    if (_finalResponse == null) {
      return _buildError('Aucune réponse de vérification reçue');
    }
    
    final status = _finalResponse!.status;
    String title;
    Color textColor;
    // IconData? overlayIcon;
    IconData overlayIcon;
    Color overlayColor;
    switch (status) {
      case 'verified':
        title = 'Identité vérifiée avec succès';
        textColor = Colors.green;
        overlayIcon = Icons.check_circle;
        overlayColor = Colors.green;
        break;
      case 'failed':
        title = 'Échec de la vérification';
        textColor = Colors.red;
        overlayIcon = Icons.cancel;
        overlayColor = Colors.red;
        break;
      case 'requires_manual_verification':
        title = 'Vérification en cours';
        textColor = Colors.black;
        overlayIcon = Icons.schedule;
        overlayColor = Colors.transparent;
        break;
      default:
        title = 'Statut de vérification';
        textColor = Colors.blue;
        overlayIcon = Icons.info;
        overlayColor = Colors.blue;
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Image.network(
                'https://www.sotaid.com/img/verify/reconnaissance-de-visage.png',
                width: 200,
                height: 200,
                errorBuilder: (context, error, stackTrace) => Icon(Icons.image, size: 80, color: Colors.grey.shade400),
              ),
              // if (overlayIcon != null)
              //   Positioned(
              Positioned(
                  bottom: 0,
                  right: 0,
                  left: 0,
                  child: Container(
                    padding: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      overlayIcon,
                      size: 20,
                      color: overlayColor,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: textColor), textAlign: TextAlign.center),
          SizedBox(height: 300),
          ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text('Terminer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), SizedBox(width: 8)],), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, padding: EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),),
          SizedBox(height: 16),
          PoweredBySotaBoost(),
        ]),
      ),
    );
  }

  Widget _buildLoading(String message) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(message, style: TextStyle(fontSize: 16)),
        ]),
      ),
    );
  }

  Widget _buildError(String message) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error, size: 64, color: Colors.red),
            SizedBox(height: 12),
            Text('Erreur', style: Theme.of(context).textTheme.headlineSmall),
            SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}
