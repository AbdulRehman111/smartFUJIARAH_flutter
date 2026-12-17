// ignore_for_file: constant_identifier_names

// ─── DOMAIN URLS ────────────────────────────────────────────
import 'package:smartfujairah/core/config/app_config.dart';

const String DOMAINURL = AppConfig.isDeveloperMode
    ? "https://dev.fujmun.gov.ae/"
    : "https://api.fujmun.gov.ae/";

const String localDomainURL = "http://localhost:14782/";
const String localDomainURL_Live = "https://api.fujmun.gov.ae/CleaningAPI/";
//const String _CLIENT_AUTH_BASE_URL =
//"${AppConfig.apiBaseUrl}CleaningAPI/api/AccountNew/";

const String _CLIENT_AUTH_BASE_URL = "http://localhost:14782/api/AccountNew/";

const String MAIN_URL = AppConfig.isDeveloperMode
    ? "https://dev.fujmun.gov.ae/CleaningAPI/api-jwt"
    : "https://api.fujmun.gov.ae/CleaningAPI/api-jwt";

const _DOMAIN_WALLET_PROD = "https://portal.fujmun.gov.ae";
const _DOMAIN_WALLET_DEV = "https://dev.fujmun.gov.ae";
const DOMAIN_WALLET = AppConfig.isDeveloperMode
    ? _DOMAIN_WALLET_DEV
    : _DOMAIN_WALLET_PROD;

const DOMAIN_EJAAR = "https://ejaar.fujmun.gov.ae";

// ─── BASE URLS ──────────────────────────────────────────────
const BASEURL = "${DOMAINURL}cleaningapi/api-jwt/apii/";

const _BASEURLWALLET_PROD = "https://portal.fujmun.gov.ae/walletWS/api/wallet/";
const _BASEURLWALLET_DEV = "https://dev.fujmun.gov.ae/walletWS/api/wallet/";

const BASEURLWALLET = AppConfig.isDeveloperModeWallet
    ? _BASEURLWALLET_DEV
    : _BASEURLWALLET_PROD;

const BASEURL_LRS = "${DOMAINURL}cleaningapi/api-jwt/lrs/";
const BASEURL_CRM = "${DOMAINURL}cleaningapi/api-jwt/crm/";
const BASEURL_WALLET_MOBILE = "${DOMAINURL}cleaningapi/api-jwt/wallet";

const KMLFilePathBaseURL = 'https://www.fujmun.gov.ae/localwebapi/KMLs/kml/';
const eSERVICEURL = "${DOMAINURL}cleaningapi/api-jwt/wsWallet";

const _FazzahMainURL_PROD =
    'https://api.fujmun.gov.ae/cleaningapi/api-jwt/fazzah/';
const _FazzahMainURL_DEV =
    'https://dev.fujmun.gov.ae/cleaningapi/api-jwt/fazzah/';
const FazzahMainURL = AppConfig.isDeveloperMode
    ? _FazzahMainURL_DEV
    : _FazzahMainURL_PROD;

const THINKGREEN_BASEURL = "${DOMAINURL}CleaningAPI/api-jwt";

const _BASEURLWALLETWEBSITE_PROD =
    "https://portal.fujmun.gov.ae/walletws/api/smartfujairah";
const _BASEURLWALLETWEBSITE_DEV =
    "https://dev.fujmun.gov.ae/walletws/api/smartfujairah";

const _BASEURL_WEBSITE_WALLET_PROD =
    "https://portal.fujmun.gov.ae/walletws/api/wallet";
const _BASEURL_WEBSITE_WALLET_DEV =
    "https://dev.fujmun.gov.ae/walletws/api/wallet";

const BASEURLWALLETWEBSITE_SMARTFUJAIRAH = AppConfig.isDeveloperModeWallet
    ? _BASEURLWALLETWEBSITE_DEV
    : _BASEURLWALLETWEBSITE_PROD;

const BASEURLWEBSITE_WALLET_CONTROLLER = AppConfig.isDeveloperMode
    ? _BASEURL_WEBSITE_WALLET_DEV
    : _BASEURL_WEBSITE_WALLET_PROD;

const _BASEURL_WALLET_FILEHANDLER_DEV =
    "https://dev.fujmun.gov.ae/WalletWS/api";
const _BASEURL_WALLET_FILEHANDLER_PROD =
    "https://portal.fujmun.gov.ae/WalletWS/api";

const BASEURL_WALLET_FILEHANDLER = AppConfig.isDeveloperModeWallet
    ? _BASEURL_WALLET_FILEHANDLER_DEV
    : _BASEURL_WALLET_FILEHANDLER_PROD;

const downloadHandlerForWalletBasePath =
    "https://api.fujmun.gov.ae/cleaningapi/api/filehandler/GetFiles?filePath=";

class Urls {
  static const String loginCustomer = "${BASEURL}AuthCustomer";
  static const String loginCompany = "${BASEURL}AuthCompany";
  static const String checkFedID = "${BASEURL}GetCustomerByFedId";
  static const String updateLoginStatus = "${BASEURL}UpdateLoginStatus";
  static const String getLoginStatus = "${BASEURL}GetLoginStatus";
  static const String encryptUrl = "${BASEURL_CRM}Encrypt";

  static const String getToken = "${_CLIENT_AUTH_BASE_URL}client/verify";
  static const String getPowChallenge = '${_CLIENT_AUTH_BASE_URL}client/init';
  static const String registerClient =
      '${_CLIENT_AUTH_BASE_URL}client/register';
  static const String bindDevice = '${_CLIENT_AUTH_BASE_URL}client/bind-device';
  // static const String registerClient =
  //     '${DOMAINURL}CleaningAPI/api/Account/client/register';
  static const String LrsReserveCodeResultService =
      "${BASEURL_LRS}LrsReserveCodeResultService";

  static const String LrsReserveCodeResultServiceSimulator =
      "${BASEURL_LRS}LrsReserveCodeResultService";

  static const String GetLRSUserPlotsDetailsService =
      "${BASEURL}GetLRSUserPlotsDetailsService";

  static const String LrsReserveCodeProcessService =
      "${BASEURL_LRS}LrsReserveCodeProcessService";

  static const String getLRSCancelRequestService =
      "${BASEURL_LRS}getLRSCancelRequestService";

  static const String lrsPlotViewOnMapService =
      "${BASEURL_LRS}LrsPlotViewOnMapService";

  static const String GetLRSUserPlotHistoryService =
      "${BASEURL}GetLRSUserPlotHistoryService";

  static const String fullservicecatelogues =
      "${_BASEURLWALLETWEBSITE_PROD}/customer/fullservicecatelogues";

  static const String RequestStatusDetails =
      "${BASEURL_LRS}RequestStatusDetails";

  static const String ReadNotification = "$eSERVICEURL/ReadNotification";

  static const String GetUserUploadFileHistoryService =
      "${BASEURL}GetUserUploadFileHistoryService";

  static const String ComplaintDetailsFazzah =
      "${BASEURLWALLET}ComplaintDetails";

  static const String GetServiceCategories =
      "${FazzahMainURL}getServiceCategories";

  static const String CheckComplaintsRefNo =
      "${FazzahMainURL}CheckComplaintsRefNo";

  static const String GetServiceBranches = "${BASEURL}GetServiceBranches";
  //UAEpass
  static const String GetCustomerbyIdn = "${BASEURL}GetCustomerbyIdn";

  static const String InsertCustomer_UAEPASS =
      "${BASEURL}InsertCustomer_UAEPASS";

  static const String getSubCompaint = "${BASEURLWALLET}getSubCompaint";

  static const String getMainComplaint = "${BASEURLWALLET}getMainCompaint";

  //Send OTP
  static const String GeneratePinCodeFazzah =
      "${BASEURL_LRS}GeneratePinCodeFazzah";

  static const String GenerateLoginOtp = "${BASEURL_CRM}GenerateOtp";
  static const String VerifyOtpCodeLogin = "${BASEURL_CRM}VerifyOtp";

  //check RequestNumber

  static const String CheckRequestNumber = "${BASEURL_LRS}CheckRequestNumber";
  static const String submitFazzaComplaints =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/fazzaComplaintsv2";
  static const String PushNotificationRegistrationPOW =
      "$THINKGREEN_BASEURL/PushNotification/PushNotificationRegistrationPOW";

  //ThinkGreen
  static const String GetCustomerRole =
      "$THINKGREEN_BASEURL/crm/GetCustomerRole";

  static const String CollectMyGarbageRequest =
      "$THINKGREEN_BASEURL/Request/CollectMyGarbageTagID";

  static const String getEmployeeBin =
      "$THINKGREEN_BASEURL/EmplyeeBinsRegister/GetEmployeeBin";

  static const String UpdateEmployeeBin =
      "$THINKGREEN_BASEURL/EmplyeeBinsRegister/UpdateEmployeeBin";

  static const String getlastRequestFeedback =
      "$THINKGREEN_BASEURL/dashboard/getlastRequestFeedback";

  static const String ServiceRating =
      "$THINKGREEN_BASEURL/campaign/ServiceRating";

  static const String getLeaveType = "$THINKGREEN_BASEURL/Request/getLeaveType";

  static const String Incentiverequest =
      "$THINKGREEN_BASEURL/Request/Incentiverequest";

  static const String leaverequest = "$THINKGREEN_BASEURL/Request/leaverequest";

  static const String uploadFiles = "$THINKGREEN_BASEURL/BinSurvey/uploadFiles";

  static const String GetNearestBins =
      "$THINKGREEN_BASEURL/BinSurvey/GetNearestBins";

  static const String GetNearestFridges =
      "$THINKGREEN_BASEURL/BinSurvey/GetNearestFridges";

  static const String submitCollectionRequest =
      "$THINKGREEN_BASEURL/Request/CollectMyGarbage";

  static const String getWasteTypes =
      "$THINKGREEN_BASEURL/lookUps/getWasteTypes";

  static const String getBinTypes = "$THINKGREEN_BASEURL/lookUps/getBinTypes";

  static const String getFoodType = "$THINKGREEN_BASEURL/lookUps/getFoodType";

  static const String getWasteTypesM =
      "$THINKGREEN_BASEURL/lookUps/getWasteTypesM";

  static const String getMyRequests =
      "$THINKGREEN_BASEURL/Request/getMyRequests";

  static const String getMyLeaveRequests =
      "$THINKGREEN_BASEURL/Request/getUserLeaveRequests";
  static const String getmyAuthorizedPersons =
      "$THINKGREEN_BASEURL/authorizedperson/getmyAuthorizedPersons";

  static const String insertAuthorizedPersons =
      "$THINKGREEN_BASEURL/authorizedperson/InsertAuthorizedPersons";

  static const String getCollectionTotalStats =
      "$THINKGREEN_BASEURL/dashboard/getCollectionTotalStats";

  static const String getCollectionTotalStats_Weekly =
      "$THINKGREEN_BASEURL/dashboard/getCollectionTotalStats_Weekly";

  static const String getCountsMainWeekly =
      "$THINKGREEN_BASEURL/dashboard/getCountsMainWeekly";
  static const String getCountsMain =
      "$THINKGREEN_BASEURL/dashboard/getCountsMain";

  static const String addSubscribeCampaign =
      "$THINKGREEN_BASEURL/campaign/subscribeCampaign";

  static const String getInspectorManjamiRequest =
      "$THINKGREEN_BASEURL/Request/getAllAssignments";
  static const String getInspectorProcessedRequests =
      "$THINKGREEN_BASEURL/Request/getProcessedAssignments";
  static const String closeAssignment =
      "$THINKGREEN_BASEURL/Request/closeAssignment";

  static const String getSuggestProjects = "${BASEURL_LRS}getSuggestProjects";

  static const String getSuggestProjectById =
      "${FazzahMainURL}getSuggestProjectById";

  static const String createSuggestedProjectRating =
      "${FazzahMainURL}createSuggestedProjectRating";

  static const String getSuggestedProjectComments =
      "${FazzahMainURL}getSuggestedProjectComments";

  static const String createSuggestedProjectComments =
      "${FazzahMainURL}createSuggestedProjectComments";

  static const String createSuggestedProjectSubmit =
      "${FazzahMainURL}createSuggestedProject";

  static const String uploadFilesMyIdea = "${FazzahMainURL}uploadFiles";

  static const String GetRequestCommentsService =
      "${BASEURL}GetRequestCommentsService";

  static const String WhereAmI = "${BASEURL_LRS}WhereAmI";

  static const String MakepaymentV3 = "${BASEURL}MakepaymentV3";

  static const String RecommendedServices =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/RecommendedServices";

  static const String IsCustomerBlockForService =
      "$eSERVICEURL/IsCustomerBlock";

  static const String shakeReport =
      "$THINKGREEN_BASEURL/SmartFujairah/SubmitShakeReport";

  static const String getPropertyDetails =
      "$BASEURL_WALLET_MOBILE/GetPropertyDetails";

  static const String getTradeLicenses =
      "$BASEURL_WALLET_MOBILE/GetTradeLicenses";

  static const String getTradeLicensesCertificate =
      "$BASEURL_WALLET_MOBILE/GetTradeLicensesCertificate";

  static const String getRentalDetails =
      "$BASEURL_WALLET_MOBILE/GetRentalDetails";

  static const String reportToUs = "${BASEURLWALLET}ConsumerComplaints";

  static const String contactUs = "${BASEURLWALLET}ContactUs";

  static const String complaintTypeReportToUs = "${BASEURLWALLET}ComplaintType";

  static const String events = "${BASEURLWALLET}Events";
  static const String news = "${BASEURLWALLET}news";

  static const String passwordChange =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/PasswordChange";

  static const String profileDetails =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/ProfileDetails";
  static const String updateCustomer =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/UpdateCustomer";

  static const String updateCompany =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/UpdateCompany";

  static const String buildingProject =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/BuildingProject";

  static const String getCRMCountries = "${BASEURLWALLET}GetCRMCountries";

  static const String getLocations = "${BASEURLWALLET}GetLocations";

  static const String getEmirates = "${BASEURLWALLET}GetEmirates";

  static const String getEmirateCities = "${BASEURLWALLET}GetEmirateCities";

  static const String getQuickPayDetailsByRef =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/QuickPay";

  static const String completePayment =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/CompletePayment";

  static const String fileUpload =
      "https://portal.fujmun.gov.ae/walletws/api/fileshandler/upload";

  static const String fetchLandOwnership =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/customer";

  static const String fetchMyOldRequests =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/customer";

  static const String getUserNotifications =
      "$_BASEURLWALLETWEBSITE_PROD/customer";

  static const String fetchWalletMyRequests =
      "$BASEURLWEBSITE_WALLET_CONTROLLER/customer";

  static const String fetchServiceCatalog =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/ServiceCatalog/";

  static const String getFiles =
      "${DOMAINURL}cleaningapi/api-jwt/filehandler/GetFileB";

  static const String fetchServiceList =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/ServicesByPId";

  static const String fetchAreaListAddressService =
      "${BASEURL_LRS}AreaListAddressService";

  static const String fetchSearchMyPlot = "$BASEURL_LRS/SearchMyPlot";

  static const String fetchBlockListService = "${BASEURL_LRS}BlockListService";

  static const String deleteCrmFile =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/DeleteCrmFile";

  static const String getCRMFiles =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/GetCRMFiles";
  static const String uploadCRMFiles =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/UploadCRMFiles";

  static const String crmfileDownloader =
      "$BASEURL_WALLET_FILEHANDLER/fileshandler/download";

  static const String paymentList =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/PaymentList";

  static const String getGeneralForm =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/GeneralForm";

  static const String insertSubmission =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/InsertSubmission";
  // static const String insertSubmission =
  //   "https://portal.fujmun.gov.ae/walletws/api/smartfujairah/InsertSubmission";

  static const String getUserNames =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/getUsernames";

  static const String addMoreFiles =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/AddFiles";

  static const String getLandCriteria =
      "$BASEURLWALLETWEBSITE_SMARTFUJAIRAH/GetLandCriteria";

  static const String generatePinCode = "${BASEURL_LRS}GeneratePinCode1";
  //  static const String generatePinCode =
  //    "https://api.fujmun.gov.ae/cleaningapi/api-jwt/lrs/GeneratePinCode";

  static const String getUserNumber = "${BASEURL_LRS}GetUserNumber";

  static const String verifyPinCode = "${BASEURL_LRS}VerifyPinCode";
  // static const String verifyPinCode =
  //    "https://api.fujmun.gov.ae/cleaningapi/api-jwt/lrs/VerifyPinCode";

  static const String updatePassword = '${BASEURL_LRS}updateUserPassword';

  // In configs.dart — add these:
  static const String getServiceCategoryList =
      '${FazzahMainURL}getServiceCategory';
  static const String getServicesByCategoryIdURL =
      '${FazzahMainURL}getServicesByCategoryId';
  static const String rateAppURL = '${FazzahMainURL}rateApp';
  static const String createServiceFeedsURL =
      '${FazzahMainURL}createServiceFeeds';
  static const String diagnostics =
      "$THINKGREEN_BASEURL/SmartFujairah/ClientDiagnostics";
}
