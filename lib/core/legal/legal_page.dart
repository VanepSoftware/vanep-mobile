enum LegalPage {
  termsOfUse('https://www.vanep.com.br/termos'),
  privacyPolicy('https://www.vanep.com.br/privacidade');

  const LegalPage(this.address);

  final String address;

  Uri get url => Uri.parse(address);
}
