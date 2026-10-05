const dataUrl = String.fromEnvironment(
  'DATA_URL',
  defaultValue: 'https://raw.githubusercontent.com/yanexr/trump-cards/main/server/data',
);

const serverUrl = String.fromEnvironment('WS_URL', defaultValue: 'wss://trump-cards-30349256327.europe-west3.run.app');

const repoUrl = 'https://github.com/yanexr/trump-cards';
const privacyUrl = 'https://sites.google.com/view/trump-quartet-privacy-policy';
const playStoreUrl = 'https://play.google.com/store/apps/details?id=com.yedesign.card_game';
const appStoreUrl = 'https://apps.apple.com/app/id6819394381';
