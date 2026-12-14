const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

/**
 * @smqr/core is vendored in vendor/smqr (a copy of smqr-api/packages/smqr) and compiled on npm install.
 * Resolving it there directly keeps Metro from following the node_modules symlink.
 * @type {import('@react-native/metro-config').MetroConfig}
 */
const config = {
  resolver: {
    unstable_enablePackageExports: true,
    unstable_conditionNames: ['react-native', 'require', 'default'],
    extraNodeModules: { '@smqr/core': path.resolve(__dirname, 'vendor/smqr') },
  },
};

module.exports = mergeConfig(getDefaultConfig(__dirname), config);
