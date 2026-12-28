// The page of the game with guns runs this before anything else.
//
// That game and the one with swords are at the same address, and browsers save by address. So here everything goes into a store
// with another name, and neither game can overwrite the settings and controls of the other. The first time, it takes along what
// was saved while they were still one game.
(() => {
	const SHARED = '/userfs';
	const OWN = '/userfs-guns';
	const FILES = 'FILE_DATA'; // Both names come from the engine.
	const open = indexedDB.open.bind(indexedDB);
	indexedDB.open = (name, version) => open(name === SHARED ? OWN : name, version);

	indexedDB.databases?.().then(stores => {
		const names = stores.map(store => store.name);
		if (names.includes(OWN) || !names.includes(SHARED)) return;
		open(SHARED).onsuccess = ({ target: { result: shared } }) => {
			if (!shared.objectStoreNames.contains(FILES)) return shared.close();
			const files = shared.transaction(FILES).objectStore(FILES);
			const paths = files.getAllKeys();
			files.getAll().onsuccess = ({ target: { result: saved } }) => {
				const own = open(OWN, shared.version);
				own.onupgradeneeded = () => {
					const kept = own.result.createObjectStore(FILES);
					kept.createIndex('timestamp', 'timestamp');
					saved.forEach((file, i) => kept.put(file, paths.result[i]));
				};
				own.onsuccess = () => own.result.close();
				shared.close();
			};
		};
	});
})();
