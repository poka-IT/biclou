# Ce que sert le serveur de l'API Cyclocity

Fichier généré par `tool/api_reference/render_server.py` depuis `tool/api_reference/server_wadl.json` : ne pas le modifier à la main. Méthode, limites et lecture : `docs/api.md` §4.7.

Relevé du 2026-12-13 (Jersey: 3.1.6 2024-04-05 08:56:06), 487 requêtes `OPTIONS` sur un compte inventé. 237 ressources, 473 méthodes. Méthodes envoyées par Biclou : 54 ; par l'app Android 3.6.1 : 84 ; par le site de Toulouse : 64.

Lecture des colonnes :

- **Nom côté serveur** : le nom de la méthode Java qui répond, tel que le serveur le déclare ;
- **Paramètres** : paramètres de requête déclarés, de type texte sauf mention ;
- **Content-Type accepté** et **Accept rendu** : types de média que la méthode accepte et rend ; un autre type reçoit `415` ou `406`. `application/` est omis : `vnd.trip.v6+json` vaut `application/vnd.trip.v6+json`, `json` vaut `application/json` ;
- **Clients** : qui envoie cette méthode (Biclou, `android` pour l'app 3.6.1, `site` pour le site de Toulouse). Vide : aucun client connu ne l'envoie.

Le serveur ne décrit pas les corps : leurs champs sont dans `docs/api.md`.

## Ressources

### `/auth/access_tokens`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `create` |  | `json` | `json` | Biclou, android |
| `POST` | `createV1` |  | `vnd.jcdecaux.cpr.v1+json` | `vnd.jcdecaux.cpr.v1+json` | Biclou, android |

### `/auth/environments/{env}/account_tokens`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `createForAccount` |  | `json` | `json` |  |
| `POST` | `createForAccountV1` |  | `vnd.jcdecaux.cpr.v1+json` | `vnd.jcdecaux.cpr.v1+json` |  |

### `/auth/environments/{environment}/client_tokens`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `createForClient` |  | `json` | `json` | Biclou, android |
| `POST` | `createForClientV1` |  | `vnd.jcdecaux.cpr.v1+json` | `vnd.jcdecaux.cpr.v1+json` | Biclou, android |

### `/contracts`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `kiwiName`, `type`, `name` | `json` | `json` | Biclou |
| `POST` | `post` |  | `json` | `json` |  |

### `/contracts/{contractName}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` | android, site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `json` | `json` |  |

### `/contracts/{contract}/accounts`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `vnd.account.v4+json` | `vnd.account.v4+json` |  |
| `GET` | `get` | `id`, `ids`, `email`, `lastName`, `firstName`, `matchLike` (boolean), `sex`, `city`, `optInSystem`, `optInPartner`, `optInPixel`, `type`, `tag`, `personalIdentifier`, `anonymous` (boolean), `createdAtUpperBound`, `updatedAtLowerBound`, `hasRelatedUpdate` (boolean), `nbSubscriptionsAssociated` (int), `nbWaitingListsAssociated` (int), `hasSubscription` (boolean), `isInWaitingList` (boolean), `kiwiId` (int), `enterpriseId`, `stationNumber` (int), `page` (int), `limit` (int), `sort`, `countTotal` (boolean) |  | `account+json`, `json`, `vnd.account.v3+json` |  |
| `GET` | `get` | `id`, `ids`, `email`, `lastName`, `firstName`, `matchLike` (boolean), `sex`, `city`, `optInSystem`, `optInPartner`, `optInPixel`, `type`, `tag`, `personalIdentifier`, `anonymous` (boolean), `createdAtUpperBound`, `updatedAtLowerBound`, `hasRelatedUpdate` (boolean), `nbSubscriptionsAssociated` (int), `nbWaitingListsAssociated` (int), `hasSubscription` (boolean), `isInWaitingList` (boolean), `kiwiId` (int), `enterpriseId`, `stationNumber` (int), `page` (int), `limit` (int), `sort`, `countTotal` (boolean) |  | `vnd.account.v4+json` |  |
| `POST` | `post` |  | `account+json`, `json`, `vnd.account.v3+json` | `account+json`, `json`, `vnd.account.v3+json` |  |
| `POST` | `post` |  | `vnd.account.v4+json` | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/accountIds`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getAccountIds` | `id`, `ids`, `email`, `lastName`, `firstName`, `matchLike` (boolean), `sex`, `city`, `optInSystem`, `optInPartner`, `optInPixel`, `type`, `tag`, `personalIdentifier`, `anonymous` (boolean), `createdAtUpperBound`, `updatedAtLowerBound`, `hasRelatedUpdate` (boolean), `nbSubscriptionsAssociated` (int), `nbWaitingListsAssociated` (int), `hasSubscription` (boolean), `isInWaitingList` (boolean), `kiwiId` (int), `enterpriseId`, `stationNumber` (int), `page` (int), `limit` (int), `sort`, `countTotal` (boolean) |  | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/exists`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `exists` | `email` |  | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/fullInfo`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `searchAccountsWithFullInfo` | `id`, `ids`, `email`, `lastName`, `firstName`, `matchLike` (boolean), `sex`, `city`, `optInSystem`, `optInPartner`, `optInPixel`, `type`, `tag`, `personalIdentifier`, `anonymous` (boolean), `createdAtUpperBound`, `updatedAtLowerBound`, `hasRelatedUpdate` (boolean), `nbSubscriptionsAssociated` (int), `nbWaitingListsAssociated` (int), `hasSubscription` (boolean), `isInWaitingList` (boolean), `kiwiId` (int), `enterpriseId`, `stationNumber` (int), `page` (int), `limit` (int), `sort`, `countTotal` (boolean) | `vnd.account.v4+json` | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/register`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `register` |  | `vnd.account.v4+json` | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `search` | `id`, `ids`, `email`, `lastName`, `firstName`, `matchLike` (boolean), `sex`, `city`, `optInSystem`, `optInPartner`, `optInPixel`, `type`, `tag`, `personalIdentifier`, `anonymous` (boolean), `createdAtUpperBound`, `updatedAtLowerBound`, `hasRelatedUpdate` (boolean), `nbSubscriptionsAssociated` (int), `nbWaitingListsAssociated` (int), `hasSubscription` (boolean), `isInWaitingList` (boolean), `kiwiId` (int), `enterpriseId`, `stationNumber` (int), `page` (int), `limit` (int), `sort`, `countTotal` (boolean) |  | `account+json`, `json`, `vnd.account.v3+json` |  |
| `GET` | `search` | `id`, `ids`, `email`, `lastName`, `firstName`, `matchLike` (boolean), `sex`, `city`, `optInSystem`, `optInPartner`, `optInPixel`, `type`, `tag`, `personalIdentifier`, `anonymous` (boolean), `createdAtUpperBound`, `updatedAtLowerBound`, `hasRelatedUpdate` (boolean), `nbSubscriptionsAssociated` (int), `nbWaitingListsAssociated` (int), `hasSubscription` (boolean), `isInWaitingList` (boolean), `kiwiId` (int), `enterpriseId`, `stationNumber` (int), `page` (int), `limit` (int), `sort`, `countTotal` (boolean) |  | `vnd.account.v4+json` |  |
| `POST` | `searchAccounts` |  | `vnd.account.v4+json` | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/users`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getUsersByContract` |  | `vnd.account.v4+json` | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/{accountEmail}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `getOne` |  |  | `account+json`, `json`, `vnd.account.v3+json` | Biclou, android, site |
| `GET` | `getOne` |  |  | `vnd.account.v4+json` | Biclou, android, site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `account+json`, `json`, `vnd.account.v3+json` | `account+json`, `json`, `vnd.account.v3+json` | Biclou, android, site |
| `PATCH` | `patch` |  | `vnd.account.v4+json` | `vnd.account.v4+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/alerts`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getAlerts` |  |  | `vnd.account.v4+json` | Biclou, android, site |
| `GET` | `getAlerts` |  |  | `account+json`, `json`, `vnd.account.v3+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/balance`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `balance` |  |  | `vnd.balance.v1+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/bikemodel`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getBikeModels` | `availabilityStart`, `availabilityEnd`, `isValid` (boolean) | `vnd.bikemodel.v1+json` | `vnd.bikemodel.v1+json` | site |

### `/contracts/{contract}/accounts/{accountId}/bookings`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getAll` | `id`, `contractName`, `accountId`, `subscriptionId`, `stationId`, `stationNumber` (int), `standNumber` (int), `bikeId`, `endTimeGreaterThan`, `endTimeLessThan`, `limit` (int), `sort` | `booking+json`, `json`, `vnd.booking.v1+json` | `booking+json`, `json`, `vnd.booking.v1+json` | Biclou, android |
| `POST` | `create` |  | `booking+json`, `json`, `vnd.booking.v1+json` | `booking+json`, `json`, `vnd.booking.v1+json` | Biclou, android |

### `/contracts/{contract}/accounts/{accountId}/cases`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getCases` | `page` (int), `size` (int) | `vnd.account.v4+json` | `vnd.account.v4+json` | site |

### `/contracts/{contract}/accounts/{accountId}/cgau`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `type` |  | `json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/devices`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `unregister` |  | `json`, `message+json`, `vnd.message.v2+json` | `json`, `message+json`, `vnd.message.v2+json` | android |
| `POST` | `register` |  | `json`, `message+json`, `vnd.message.v2+json` | `json`, `message+json`, `vnd.message.v2+json` | android |

### `/contracts/{contract}/accounts/{accountId}/devices/account`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `unregisterDevicesByAccount` |  |  | `json`, `message+json`, `vnd.message.v2+json` |  |

### `/contracts/{contract}/accounts/{accountId}/documents`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` | android |
| `POST` | `create` |  | `multipart/form-data` | `json` | android |

### `/contracts/{contract}/accounts/{accountId}/documents/{documentId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` |  |
| `HEAD` | `head` |  |  |  |  |

### `/contracts/{contract}/accounts/{email}/id`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/mail`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `post` |  | `multipart/form-data` |  | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/offerGroups/{groupId}/offers`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getGroupOffersV3` | `platform` |  | `vnd.account.v4+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/offers`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOffersFirstSubscription` | `platform` |  | `vnd.offer.v2+json` | Biclou, android, site |
| `GET` | `getOffersFirstSubscription` | `platform` |  | `account+json`, `json`, `vnd.account.v3+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/parkings/{parkId}/open`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `openGate` |  |  | `json`, `parkings+json`, `vnd.parkings.v1+json` | android |

### `/contracts/{contract}/accounts/{accountId}/patchMail`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `HEAD` | `headPatchMail` |  |  |  |  |

### `/contracts/{contract}/accounts/{accountId}/pay`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `pay` |  | `vnd.pay.v1+json` | `vnd.pay.v1+json` |  |

### `/contracts/{contract}/accounts/{accountId}/pay/checkout`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `generate` |  | `vnd.pay.v1+json` | `vnd.pay.v1+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/pay/payment-infos`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `find` |  |  | `vnd.pay.v2+json` |  |
| `GET` | `find` |  |  | `json`, `pay+json`, `vnd.pay.v1+json` |  |
| `POST` | `create` |  | `vnd.pay.v2+json` | `vnd.pay.v2+json` |  |
| `POST` | `create` |  | `json`, `pay+json`, `vnd.pay.v1+json` | `json`, `pay+json`, `vnd.pay.v1+json` |  |

### `/contracts/{contract}/accounts/{accountId}/pay/payment-infos/register`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `register` |  | `vnd.pay.v2+json` | `vnd.pay.v2+json` |  |
| `POST` | `register` |  | `json`, `pay+json`, `vnd.pay.v1+json` | `json`, `pay+json`, `vnd.pay.v1+json` |  |

### `/contracts/{contract}/accounts/{accountId}/payment`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `get` |  |  | `json`, `payment+json`, `vnd.payment.v3+json` | Biclou, android, site |
| `POST` | `post` |  | `json`, `payment+json`, `vnd.payment.v3+json` | `json`, `payment+json`, `vnd.payment.v3+json` |  |

### `/contracts/{contract}/accounts/{accountId}/payment/invalidate`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `invalidate` |  |  | `json`, `payment+json`, `vnd.payment.v3+json` |  |

### `/contracts/{contract}/accounts/{accountId}/periods`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findAll` | `type`, `sort`, `periodIds` |  | `vnd.subscription.v5+json` | android |

### `/contracts/{contract}/accounts/{accountId}/periods/{periodId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findOne` |  |  | `vnd.subscription.v5+json` |  |

### `/contracts/{contract}/accounts/{accountId}/processes`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `post` | `returns` | `*/*`, `processes+json`, `vnd.processes.v2+json` | `json`, `processes+json`, `vnd.processes.v2+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/processes/{id}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `cancelled` | `returns` | `*/*`, `processes+json`, `vnd.processes.v2+json` | `json`, `processes+json`, `vnd.processes.v2+json` |  |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` | `returns` | `*/*`, `processes+json`, `vnd.processes.v2+json` | `json`, `processes+json`, `vnd.processes.v2+json` | site |

### `/contracts/{contract}/accounts/{accountEmail}/read`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `HEAD` | `headRead` |  |  |  |  |

### `/contracts/{contract}/accounts/{accountId}/rewards`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `vnd.rewards.v5+json` | Biclou, android, site |
| `PATCH` | `createOrUpdate` |  | `vnd.rewards.v5+json` | `vnd.rewards.v5+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/rewards/consume/promocode`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `consumeInPromocode` |  |  | `vnd.rewards.v4+json` | Biclou, android |

### `/contracts/{contract}/accounts/{accountId}/rewards/history`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getJournal` | `page` (int), `limit` (int), `readStatus`, `direction` |  | `vnd.rewards.v5+json` | Biclou, android |
| `PATCH` | `patchRewardJournalById` |  | `vnd.rewards.v5+json` |  |  |

### `/contracts/{contract}/accounts/{accountId}/sales`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `findAll` | `id`, `ids`, `accountEmail`, `infoType`, `infoId`, `externalRef`, `subscriptionId`, `subscriptionTypes`, `status`, `natures`, `direction`, `accountTypes`, `saleDateAfter`, `saleDateBefore`, `createdAfter`, `createdBefore`, `updatedAfter`, `updatedBefore`, `isCautionCheckedDate` (boolean), `orderByProperty`, `orderByDirection`, `minimalAmount` (int), `maximalAmount` (int), `limit` (int), `page` (int), `hasDefects` (boolean), `tripMinimalDuration` (int), `tripMaximalDuration` (int) | `vnd.sale.v1+json` | `vnd.sale.v1+json` | Biclou, android |
| `PATCH` | `extractPartnerSales` | `saleDateAfter`, `saleDateBefore`, `subscriptionTypes`, `natures`, `statuses` | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |
| `POST` | `create` |  | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |

### `/contracts/{contract}/accounts/{accountId}/sales/{saleId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findOne` |  |  | `vnd.sale.v1+json` |  |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` | `patchRelatedSales` (boolean) | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |

### `/contracts/{contract}/accounts/{accountId}/stationbookmarks/{stationId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  | Biclou, android, site |
| `POST` | `post` |  |  | `vnd.account.v4+json` | Biclou, android, site |
| `POST` | `post` |  |  | `*/*` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/stats`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `startDate`, `endDate`, `period`, `statsType` | `vnd.stats.v1+json` | `vnd.stats.v1+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/subscriptions`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `get` | `updateStatus` (boolean), `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` | Biclou, android, site |
| `POST` | `post` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `getOne` | `updateStatus` (boolean), `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` | Biclou, android, site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patchSubscription` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` | android, site |

### `/contracts/{contract}/accounts/{id}/subscriptions/{kiwiId}/balance`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `balance` |  |  | `vnd.balance.v1+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/periods`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `create` |  | `vnd.subscription.v4+json` | `vnd.subscription.v4+json` |  |
| `POST` | `create` |  | `vnd.subscription.v5+json` | `vnd.subscription.v5+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/periods/{periodId}/reports`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getReceipt` |  |  | `json`, `pdf` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/promocode/associate`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `associatePromocode` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/renewaloffers`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOffersRenewSubscription` | `platform` |  | `vnd.renewalOffer.v2+json` | android, site |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/rentbike`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `isRentedBike` |  |  | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/statuses`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findAll` |  |  | `vnd.subscription.v6+json` | Biclou, android, site |
| `POST` | `add` | `partialClosingInKiwi` (boolean) | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/statuses/{status}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `remove` |  |  |  |  |
| `GET` | `findOne` |  |  | `vnd.subscription.v6+json` |  |
| `HEAD` | `head` |  |  |  |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/trips`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `start`, `end`, `subscriptionRef`, `status` | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |
| `POST` | `releaseBike` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` | Biclou, android |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/trips/ongoing`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findOngoing` |  |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/subscriptions/{subscriptionId}/via`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `askVia` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` | android |

### `/contracts/{contract}/accounts/{accountId}/tempAccesses`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `post` |  | `vnd.account.v4+json` | `vnd.account.v4+json` |  |
| `POST` | `post` |  | `account+json`, `json`, `vnd.account.v3+json` | `account+json`, `json`, `vnd.account.v3+json` |  |

### `/contracts/{contract}/accounts/{accountId}/transactions`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `get` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int) | `vnd.invoices.v2+json` | `vnd.invoices.v2+json` | Biclou, android, site |
| `GET` | `get` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int) | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` | Biclou, android, site |
| `POST` | `createFromSales` |  | `vnd.invoices.v2+json` | `vnd.invoices.v2+json` |  |
| `POST` | `createFromSales` |  | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |

### `/contracts/{contract}/accounts/{accountId}/transactions/{transactionId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `vnd.invoices.v2+json` | Biclou, android, site |
| `GET` | `getOne` |  |  | `vnd.invoices.v4+json` | Biclou, android, site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `vnd.invoices.v2+json` | `vnd.invoices.v2+json` |  |
| `PATCH` | `patch` |  | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |

### `/contracts/{contract}/accounts/{accountId}/transactions/{transactionId}/bill`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getBill` |  |  | `vnd.transaction.v1+pdf` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/trips`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `start`, `end`, `subscriptionRef`, `status` | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` | Biclou, android, site |

### `/contracts/{contract}/accounts/{accountId}/trips/ongoing`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findOngoing` |  |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | Biclou, android |

### `/contracts/{contract}/accounts/{accountId}/trips/{tripId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `HEAD` | `head` |  |  |  |  |

### `/contracts/{contract}/accounts/{accountId}/trips/{tripId}/rate`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `rateBike` |  | `json`, `trip+json`, `vnd.trip.v5+json` | `json`, `trip+json`, `vnd.trip.v5+json` | Biclou, android |
| `POST` | `rateBike` |  | `vnd.trip.v6+json` | `vnd.trip.v6+json` | Biclou, android |

### `/contracts/{contract}/accounts/{accountId}/trips/{tripId}/resume`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `resumeTrip` |  |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/trips/{tripId}/reversal`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `reversal` |  |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/accounts/{accountId}/trips/{tripId}/route`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getTripRoute` |  |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | android |
| `POST` | `addTripRoute` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  | android |

### `/contracts/{contract}/accounts/{accountId}/user`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getIdentityProviderAccountInfo` |  |  | `vnd.account.v4+json` |  |

### `/contracts/{contract}/accounts/{accountId}/users/mail`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PATCH` | `changeUserEmail` |  | `vnd.account.v4+json` |  |  |

### `/contracts/{contract}/accounts/{accountId}/users/password`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `updatePassword` |  | `vnd.account.v4+json` |  |  |

### `/contracts/{contract}/accounts/{accountId}/users/reset`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `sendUpdatePasswordMail` |  |  |  |  |

### `/contracts/{contract}/accounts/{accountId}/write`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `HEAD` | `headWrite` |  |  |  |  |

### `/contracts/{contract}/assets`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` |  |
| `POST` | `create` |  | `multipart/form-data` | `json` |  |

### `/contracts/{contract}/assets/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `search` |  | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` |  |

### `/contracts/{contract}/assets/{documentId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` | android, site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` | `document+json`, `json`, `vnd.document.v2+json`, `vnd.document.v3+json` |  |

### `/contracts/{contract}/badges/{badgeId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` | android, site |
| `GET` | `getOne` |  |  | `vnd.badge.v2+json` | android, site |

### `/contracts/{contract}/badges/{badgeId}/logo`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getLogo` |  |  | `json` | android, site |
| `GET` | `getLogo` |  |  | `vnd.badge.v2+json` | android, site |

### `/contracts/{contract}/bikemodels`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getAll` | `availabilityStart`, `availabilityEnd`, `isValid` (boolean) | `json` | `json` | android, site |

### `/contracts/{contract}/bikemodels/{id}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `getOne` |  |  | `json` | site |

### `/contracts/{contract}/bikemodels/{id}/picture`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getPicture` |  |  | `json` | site |

### `/contracts/{contract}/bikes`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByCriteria` | `stationNumber` (int), `number`, `type`, `status`, `hasLock` (boolean), `numberSearch`, `lockBatteryLevel` (int), `bikeBatteryLevel` (int), `isOutsideStation` (boolean), `bikeTopSwVersion`, `bikeTopHwVersion`, `motorControllerSwVersion`, `motorControllerHwVersion`, `bmsSwVersion`, `zedSwVersion`, `bikeBatteryMvMin` (int), `bikeBatteryMvMax` (int), `bikeBatteryPercentageMin` (int), `bikeBatteryPercentageMax` (int), `shouldGetBikesDatesFromKiwi` (boolean), `shouldGetUnavailableBikes` (boolean) | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` | Biclou, android |
| `GET` | `findByCriteria` | `stationNumber` (int), `number`, `type`, `status`, `hasLock` (boolean), `numberSearch`, `lockBatteryLevel` (int), `bikeBatteryLevel` (int), `isOutsideStation` (boolean), `bikeTopSwVersion`, `bikeTopHwVersion`, `motorControllerSwVersion`, `motorControllerHwVersion`, `bmsSwVersion`, `zedSwVersion`, `bikeBatteryMvMin` (int), `bikeBatteryMvMax` (int), `bikeBatteryPercentageMin` (int), `bikeBatteryPercentageMax` (int), `shouldGetBikesDatesFromKiwi` (boolean), `shouldGetUnavailableBikes` (boolean) | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` | Biclou, android |
| `GET` | `findByCriteria` | `stationNumber` (int), `number`, `type`, `status`, `hasLock` (boolean), `numberSearch`, `lockBatteryLevel` (int), `bikeBatteryLevel` (int), `isOutsideStation` (boolean), `bikeTopSwVersion`, `bikeTopHwVersion`, `motorControllerSwVersion`, `motorControllerHwVersion`, `bmsSwVersion`, `zedSwVersion`, `bikeBatteryMvMin` (int), `bikeBatteryMvMax` (int), `bikeBatteryPercentageMin` (int), `bikeBatteryPercentageMax` (int), `shouldGetBikesDatesFromKiwi` (boolean), `shouldGetUnavailableBikes` (boolean) | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` | Biclou, android |
| `GET` | `findByCriteria` | `stationNumber` (int), `number`, `type`, `status`, `hasLock` (boolean), `numberSearch`, `lockBatteryLevel` (int), `bikeBatteryLevel` (int), `isOutsideStation` (boolean), `bikeTopSwVersion`, `bikeTopHwVersion`, `motorControllerSwVersion`, `motorControllerHwVersion`, `bmsSwVersion`, `zedSwVersion`, `bikeBatteryMvMin` (int), `bikeBatteryMvMax` (int), `bikeBatteryPercentageMin` (int), `bikeBatteryPercentageMax` (int), `shouldGetBikesDatesFromKiwi` (boolean), `shouldGetUnavailableBikes` (boolean) | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | Biclou, android |
| `POST` | `create` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `create` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `create` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `create` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/block`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `blockBikes` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/checks`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `checks` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |  |

### `/contracts/{contract}/bikes/diagnostics`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `createDiagnostics` |  | `diagnostics+json`, `json`, `vnd.diagnostics.v1+json` | `diagnostics+json`, `json`, `vnd.diagnostics.v1+json` |  |

### `/contracts/{contract}/bikes/firmwares`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getBikeFirmwarePage` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `getBikeFirmwarePage` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `getBikeFirmwarePage` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `getBikeFirmwarePage` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/maintenance/page`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getBikesMaintenancePage` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `getBikesMaintenancePage` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `getBikesMaintenancePage` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `getBikesMaintenancePage` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/maintenance/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getBikesForMaintenance` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `getBikesForMaintenance` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `getBikesForMaintenance` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `getBikesForMaintenance` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/page`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `get` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `getPage` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `getPage` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `getPage` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/ratings`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getSome` | `id` |  | `vnd.bikes.v1+json` |  |
| `GET` | `getSome` | `bikeNumber` |  | `vnd.bikes.v2+json` |  |
| `GET` | `getSome` | `bikeNumber` |  | `vnd.bikes.v3+json` |  |
| `GET` | `getSome` | `bikeNumber` |  | `vnd.bikes.v4+json` |  |
| `GET` | `getSome` | `bikeNumber` |  | `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/reset`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `reset` | `id` |  | `vnd.bikes.v1+json` |  |
| `POST` | `reset` | `bikeNumber` |  | `vnd.bikes.v2+json` |  |
| `POST` | `reset` | `bikeNumber` |  | `vnd.bikes.v3+json` |  |
| `POST` | `reset` | `bikeNumber` |  | `vnd.bikes.v4+json` |  |
| `POST` | `reset` | `bikeNumber` |  | `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `search` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `search` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `search` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/{bikeNumber}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `archive` |  |  | `vnd.bikes.v1+json` |  |
| `DELETE` | `archive` |  |  | `vnd.bikes.v2+json` |  |
| `DELETE` | `archive` |  |  | `vnd.bikes.v3+json` |  |
| `DELETE` | `archive` |  |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |
| `GET` | `findById` |  |  | `vnd.bikes.v2+json` |  |
| `GET` | `findById` |  |  | `vnd.bikes.v3+json` |  |
| `GET` | `findById` |  |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |
| `GET` | `get` |  |  | `vnd.bikes.v1+json` |  |
| `GET` | `getByCode` |  |  | `vnd.bikes.v1+json` |  |
| `GET` | `getByCode` |  |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |
| `PATCH` | `update` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `PATCH` | `update` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `PATCH` | `update` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `PATCH` | `update` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/{bikeNumber}/block`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `block` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `block` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/{bikeNumber}/diagnostics`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getDiagnostics` | `onlyKO` (boolean) | `diagnostics+json`, `json`, `vnd.diagnostics.v1+json` | `diagnostics+json`, `json`, `vnd.diagnostics.v1+json` |  |

### `/contracts/{contract}/bikes/{bikeId}/firmwares`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getBikeFirmwareByBikeId` |  |  | `vnd.bikes.v1+json` |  |
| `GET` | `getBikeFirmwareByBikeId` |  |  | `vnd.bikes.v2+json` |  |
| `GET` | `getBikeFirmwareByBikeId` |  |  | `vnd.bikes.v3+json` |  |
| `GET` | `getBikeFirmwareByBikeId` |  |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/{bikeNumber}/locks`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `associate` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `associate` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `associate` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `associate` |  | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/{bikeNumber}/ratings`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `vnd.bikes.v1+json` |  |
| `GET` | `get` |  |  | `vnd.bikes.v2+json` |  |
| `GET` | `get` |  |  | `vnd.bikes.v3+json` |  |
| `GET` | `get` |  |  | `vnd.bikes.v4+json` |  |
| `GET` | `get` |  |  | `vnd.bikes.v5+json` |  |
| `POST` | `create` |  | `vnd.bikes.v1+json` | `vnd.bikes.v1+json` |  |
| `POST` | `rate` |  | `vnd.bikes.v2+json` | `vnd.bikes.v2+json` |  |
| `POST` | `rate` |  | `vnd.bikes.v3+json` | `vnd.bikes.v3+json` |  |
| `POST` | `rate` |  | `vnd.bikes.v4+json` | `vnd.bikes.v4+json` |  |
| `POST` | `rate` |  | `vnd.bikes.v5+json` | `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bikes/{bikeNumber}/unblock`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `unblock` | `agentId` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` | `vnd.bikes.v4+json`, `vnd.bikes.v5+json` |  |

### `/contracts/{contract}/bookings`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getAll` | `id`, `contractName`, `accountId`, `subscriptionId`, `stationId`, `stationNumber` (int), `standNumber` (int), `bikeId`, `endTimeGreaterThan`, `endTimeLessThan`, `limit` (int), `sort` | `booking+json`, `json`, `vnd.booking.v1+json` | `booking+json`, `json`, `vnd.booking.v1+json` |  |

### `/contracts/{contract}/campaigns`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `campaignType`, `validityStart`, `validityEnd`, `friend` (boolean), `sponsorship` (boolean) | `json` | `json` |  |

### `/contracts/{contract}/campaigns/{id}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` | android |

### `/contracts/{contract}/cards`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `vnd.card.v3+json` | `vnd.card.v3+json` |  |
| `POST` | `get` |  | `vnd.card.v3+json` | `vnd.card.v3+json` |  |

### `/contracts/{contract}/cards/bind`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `bind` |  | `vnd.card.v3+json` | `vnd.card.v3+json` |  |

### `/contracts/{contract}/cards/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getCardInfos` | `badgeId`, `firstName`, `lastName`, `birthDate` | `vnd.card.v3+json` | `vnd.card.v3+json` |  |

### `/contracts/{contract}/cgau`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `validityStart`, `type`, `isValid` (boolean) | `cgau+json`, `json`, `vnd.cgau.v1+json` | `cgau+json`, `json`, `vnd.cgau.v1+json` | Biclou, android |
| `GET` | `get` | `validityStart`, `type`, `isValid` (boolean) | `vnd.cgau.v2+json` | `vnd.cgau.v2+json` | Biclou, android |
| `POST` | `post` |  | `cgau+json`, `json`, `vnd.cgau.v1+json` | `cgau+json`, `json`, `vnd.cgau.v1+json` |  |
| `POST` | `post` |  | `vnd.cgau.v2+json` | `vnd.cgau.v2+json` |  |

### `/contracts/{contract}/cgau/valid`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getValidCgau` |  |  | `cgau+json`, `json`, `vnd.cgau.v1+json` |  |

### `/contracts/{contract}/cgau/{type}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `cgau+json`, `json`, `vnd.cgau.v1+json` |  |
| `PATCH` | `patch` |  | `cgau+json`, `json`, `vnd.cgau.v1+json` | `cgau+json`, `json`, `vnd.cgau.v1+json` |  |

### `/contracts/{contract}/cgau/{id}/file`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getFile` |  |  | `cgau+json`, `json`, `vnd.cgau.v1+json` | site |

### `/contracts/{contract}/cgau/{type}/valid`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getValidCgau` |  |  | `vnd.cgau.v2+json` | Biclou, android, site |

### `/contracts/{contract}/cgau/{type}/valid/file`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getValidFile` |  |  | `vnd.cgau.v2+json` | Biclou, android, site |

### `/contracts/{contract}/cgau/{type}/versions/{version}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `vnd.cgau.v2+json` |  |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `vnd.cgau.v2+json` | `vnd.cgau.v2+json` |  |

### `/contracts/{contract}/cgau/{type}/versions/{version}/file`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getFile` |  |  | `vnd.cgau.v2+json` | android |

### `/contracts/{contract}/contents`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findRead` | `contentType`, `locale` |  | `json` | android |

### `/contracts/{contract}/defect-type-groups`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByCriteria` | `locale`, `withDefectTypes` (boolean) | `vnd.defect-type-group.v1+json` | `vnd.defect-type-group.v1+json` | Biclou, android |

### `/contracts/{contract}/defect-types`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByCriteria` | `domain`, `category`, `active` (boolean), `familyIds`, `skillIds` | `vnd.defect-type.v2+json` | `vnd.defect-type.v2+json` |  |
| `GET` | `findByCriteria` | `domain`, `category`, `active` (boolean), `familyIds`, `skillIds` | `defect-type+json`, `json`, `vnd.defect-type.v1+json` | `defect-type+json`, `json`, `vnd.defect-type.v1+json` |  |
| `POST` | `create` |  | `vnd.defect-type.v2+json` | `vnd.defect-type.v2+json` |  |
| `POST` | `create` |  | `defect-type+json`, `json`, `vnd.defect-type.v1+json` | `defect-type+json`, `json`, `vnd.defect-type.v1+json` |  |

### `/contracts/{contract}/defect-types/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `searchByContractNameAndCriteria` |  | `vnd.defect-type.v2+json` | `vnd.defect-type.v2+json` |  |
| `POST` | `searchByContractNameAndCriteria` |  | `defect-type+json`, `json`, `vnd.defect-type.v1+json` | `defect-type+json`, `json`, `vnd.defect-type.v1+json` |  |

### `/contracts/{contract}/defect-types/{defectTypeId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findById` |  |  | `vnd.defect-type.v2+json` |  |
| `GET` | `findById` |  |  | `defect-type+json`, `json`, `vnd.defect-type.v1+json` |  |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `vnd.defect-type.v2+json` | `vnd.defect-type.v2+json` |  |
| `PATCH` | `patch` |  | `defect-type+json`, `json`, `vnd.defect-type.v1+json` | `defect-type+json`, `json`, `vnd.defect-type.v1+json` |  |

### `/contracts/{contract}/defects`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByContractNameAndCriteria` | `status`, `furnitureNumber`, `limit` (int), `categoryType` | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `GET` | `findByContractNameAndCriteria` | `status`, `furnitureNumber`, `limit` (int), `categoryType` | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |
| `POST` | `createAllByContractName` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `createAllByContractName` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/calculated`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `createCalculatedDefectsByContractName` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `createCalculatedDefectsByContractName` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/close`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PATCH` | `closeOpenedStationAndStandDefectsByStationNumberAndNonExistingStand` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/close/calculated`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `closeAllCalculatedDefectsRelatedToCalculatedDefectsDTO` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `closeAllCalculatedDefectsRelatedToCalculatedDefectsDTO` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/close/system`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `closeAllSystemDefectsRelatedToSystemDefectsDTO` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `closeAllSystemDefectsRelatedToSystemDefectsDTO` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/export`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `exportDefectsCsvFileByContractNameAndCriteria` |  | `vnd.defect.v1+json` | `vnd.defect.v1+zip` |  |
| `POST` | `exportDefectsCsvFileByContractNameAndCriteria` |  | `vnd.defect.v2+json` | `vnd.defect.v2+zip` |  |

### `/contracts/{contract}/defects/furnitureNumber/{furnitureNumber}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `closeAllDefectsRelatedToAFurniture` | `lessThanOrEqualsOpenDate` | `vnd.defect.v1+json` |  |  |
| `POST` | `closeAllDefectsRelatedToAFurniture` | `lessThanOrEqualsOpenDate` | `vnd.defect.v2+json` |  |  |

### `/contracts/{contract}/defects/manage/system`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `openAndCloseAllSystemDefectsRelatedToSystemDefects` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `openAndCloseAllSystemDefectsRelatedToSystemDefects` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `searchByContractNameAndCriteria` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `searchByContractNameAndCriteria` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/status`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PATCH` | `patchAllByContractName` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `PATCH` | `patchAllByContractName` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/system`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `createSystemDefectsByContractName` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `POST` | `createSystemDefectsByContractName` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/defects/{defectId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` | `agentLogin` | `vnd.defect.v1+json` |  |  |
| `DELETE` | `delete` | `agentLogin` | `vnd.defect.v2+json` |  |  |

### `/contracts/{contract}/defects/{defectId}/status`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PATCH` | `patch` |  | `vnd.defect.v1+json` | `vnd.defect.v1+json` |  |
| `PATCH` | `patch` |  | `vnd.defect.v2+json` | `vnd.defect.v2+json` |  |

### `/contracts/{contract}/documents`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `post` |  | `json` | `json` |  |

### `/contracts/{contract}/documents/{documentId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `getOne` |  |  | `json` | site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `json` | `json` |  |

### `/contracts/{contract}/events`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getActives` | `page` (int), `size` (int) |  | `json` | Biclou, android |
| `POST` | `create` |  | `json` | `json` |  |

### `/contracts/{contract}/events/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `get` |  |  | `json` |  |

### `/contracts/{contract}/events/{eventId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  | `json` |  |
| `GET` | `get` |  |  | `json` | android |
| `PUT` | `update` |  | `json` | `json` |  |

### `/contracts/{contract}/faqs`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `create` |  | `faq+json`, `json`, `vnd.faq.v1+json` | `faq+json`, `json`, `vnd.faq.v1+json` |  |
| `POST` | `create` |  | `vnd.faq.v2+json` | `vnd.faq.v2+json` |  |

### `/contracts/{contract}/faqs/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findAll` |  | `faq+json`, `json`, `vnd.faq.v1+json` | `faq+json`, `json`, `vnd.faq.v1+json` |  |
| `GET` | `findAll` |  | `vnd.faq.v2+json` | `vnd.faq.v2+json` |  |
| `POST` | `get` |  | `faq+json`, `json`, `vnd.faq.v1+json` | `faq+json`, `json`, `vnd.faq.v1+json` | Biclou, android |
| `POST` | `get` |  | `vnd.faq.v2+json` | `vnd.faq.v2+json` | Biclou, android |

### `/contracts/{contract}/faqs/{faqId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  | `faq+json`, `json`, `vnd.faq.v1+json` |  |
| `DELETE` | `delete` |  |  | `vnd.faq.v2+json` |  |
| `GET` | `get` |  |  | `faq+json`, `json`, `vnd.faq.v1+json` |  |
| `GET` | `get` |  |  | `vnd.faq.v2+json` |  |
| `PUT` | `update` |  | `faq+json`, `json`, `vnd.faq.v1+json` | `faq+json`, `json`, `vnd.faq.v1+json` |  |
| `PUT` | `update` |  | `vnd.faq.v2+json` | `vnd.faq.v2+json` |  |

### `/contracts/{contract}/features`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getFeatures` |  |  | `json` | site |

### `/contracts/{contract}/features/{featureName}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `deactivateFeature` |  |  |  |  |
| `GET` | `getOneFeature` |  |  | `json` |  |
| `HEAD` | `head` |  |  |  |  |
| `POST` | `activateFeature` |  | `json` | `json` |  |

### `/contracts/{contract}/gbfs/{version}/station_information.json`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `generateStationInformationCatalogByContract` |  |  | `json` | Biclou, android |

### `/contracts/{contract}/gbfs/{version}/station_status.json`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `generateStationStatusCatalogByContract` |  |  | `json` | Biclou, android |

### `/contracts/{contract}/items`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `isValid` (boolean) | `json` | `json` |  |

### `/contracts/{contract}/items/{itemId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` |  |

### `/contracts/{contract}/items/{itemId}/logo`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getLogo` |  |  | `json` | android, site |

### `/contracts/{contract}/locales`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findAll` |  |  | `json` |  |

### `/contracts/{contract}/locales/{locale}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `findOne` |  |  | `json` |  |
| `HEAD` | `head` |  |  |  |  |
| `POST` | `create` |  |  | `json` |  |

### `/contracts/{contract}/locales/{locale}/proofs`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `isTacitRenewal` (boolean), `age` (int), `sort`, `id` | `json` | `json` |  |
| `POST` | `post` |  | `json` | `json` |  |

### `/contracts/{contract}/locales/{locale}/proofs/{proofId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` | site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `json` | `json` |  |

### `/contracts/{contract}/news`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getActives` | `page` (int), `size` (int) |  | `json` |  |
| `POST` | `create` |  | `json` | `json` |  |

### `/contracts/{contract}/news/feed/{platform}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getFeed` |  |  | `rss+xml` | Biclou, android |

### `/contracts/{contract}/news/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `get` |  |  | `json` |  |

### `/contracts/{contract}/news/{newsId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  | `json` |  |
| `GET` | `get` |  |  | `json` |  |
| `PUT` | `update` |  | `json` | `json` |  |

### `/contracts/{contract}/offerGroups`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `platform`, `closestLocale` (boolean) | `json` | `json` | Biclou, android, site |
| `GET` | `get` | `platform`, `closestLocale` (boolean) | `vnd.offer.v2+json` | `vnd.offer.v2+json` | Biclou, android, site |
| `POST` | `post` |  | `json` | `json` |  |
| `POST` | `post` |  | `vnd.offer.v2+json` | `vnd.offer.v2+json` |  |

### `/contracts/{contract}/offerGroups/{offerGroupId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` | `closestLocale` (boolean) |  | `json` |  |
| `GET` | `getOne` | `closestLocale` (boolean) |  | `vnd.offer.v2+json` |  |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `json` | `json` |  |
| `PATCH` | `patch` |  | `vnd.offer.v2+json` | `vnd.offer.v2+json` |  |

### `/contracts/{contract}/offerGroups/{offerGroupId}/offers`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOffers` | `offerIds`, `type`, `platform`, `validityStart`, `validityEnd`, `ratePlanId`, `kiwiSubtype` (int), `accountType`, `displayExpiredBadges` (boolean) | `json` | `json` | Biclou, android, site |
| `GET` | `getOffers` | `offerIds`, `type`, `platform`, `validityStart`, `validityEnd`, `ratePlanId`, `kiwiSubtype` (int), `accountType`, `displayExpiredBadges` (boolean) | `vnd.offer.v2+json` | `vnd.offer.v2+json` | Biclou, android, site |

### `/contracts/{contract}/offerGroups/{offerGroupId}/picture`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getPicture` |  |  | `vnd.offer.v2+json` | site |

### `/contracts/{contract}/offers`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `offerIds`, `type`, `platform`, `validityStart`, `validityEnd`, `ratePlanId`, `kiwiSubtype` (int), `accountType`, `displayExpiredBadges` (boolean) | `json`, `offer+json`, `vnd.offer.v1+json` | `json`, `offer+json`, `vnd.offer.v1+json` | Biclou, android, site |
| `GET` | `get` | `offerIds`, `type`, `platform`, `validityStart`, `validityEnd`, `ratePlanId`, `kiwiSubtype` (int), `accountType`, `displayExpiredBadges` (boolean) | `vnd.offer.v2+json` | `vnd.offer.v2+json` | Biclou, android, site |

### `/contracts/{contract}/offers/{offerId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` | `displayExpiredBadges` (boolean) |  | `json`, `offer+json`, `vnd.offer.v1+json` | Biclou, android, site |
| `GET` | `getOne` | `displayExpiredBadges` (boolean) |  | `vnd.offer.v2+json` | Biclou, android, site |

### `/contracts/{contract}/offers/{offerId}/badges/{badgeId}/packages`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getPackage` |  | `json` | `json` | android |

### `/contracts/{contract}/offers/{offerId}/packages`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getPackage` |  | `json` | `json` | android |

### `/contracts/{contract}/offers/{offerId}/price`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getPrice` |  | `vnd.offer.v2+json` | `vnd.offer.v2+json` | site |

### `/contracts/{contract}/offers/{offer}/reports`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `sendOfferApplication` |  | `json` | `json` | site |

### `/contracts/{contract}/offers/{offerId}/supplements`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `isValid` (boolean) | `json` | `json` | android, site |

### `/contracts/{contract}/offers/{offerId}/supplements/badges/{badgeId}/packages`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getPackage` |  | `json` | `json` | Biclou, android, site |

### `/contracts/{contract}/offers/{offerId}/supplements/packages`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getPackage` |  | `json` | `json` | android, site |

### `/contracts/{contract}/offers/{offerId}/supplements/{supplementId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` |  |

### `/contracts/{contract}/offers/{offerId}/supplements/{supplementId}/items`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getItems` |  |  | `json` | android, site |

### `/contracts/{contract}/options`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `optionType`, `offerId` (long), `isValid` (boolean) | `json` | `json` | android, site |

### `/contracts/{contract}/options/{id}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` |  |

### `/contracts/{contract}/options/{id}/logo`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getLogo` |  |  | `json` | site |

### `/contracts/{contract}/parkings`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `number` (int), `name`, `accessType`, `lockerType`, `status`, `hasElectricSupport` (boolean), `hasSurveillance` (boolean), `isFree` (boolean), `isOffStreet` (boolean), `hasSensors` (boolean), `gateId`, `hasControlledOpening` (boolean) | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` | android, site |
| `POST` | `create` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |

### `/contracts/{contract}/parkings/page`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `get` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |

### `/contracts/{contract}/parkings/report`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `generateReport` | `startDate`, `endDate`, `intervalType`, `number` (int), `name`, `accessType`, `lockerType`, `status`, `hasElectricSupport` (boolean), `hasSurveillance` (boolean), `isFree` (boolean), `hasControlledOpening` (boolean), `isOffStreet` (boolean) | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |

### `/contracts/{contract}/parkings/send_report`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `generateAndSendReport` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |  |

### `/contracts/{contract}/parkings/sensor-integrations`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `updateSensorIntegration` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |

### `/contracts/{contract}/parkings/{id}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `archive` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |  |
| `GET` | `getOne` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` | site |
| `PUT` | `update` |  | `json`, `parkings+json`, `vnd.parkings.v1+json` | `json`, `parkings+json`, `vnd.parkings.v1+json` |  |

### `/contracts/{contract}/proofs/{proofId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` |  |  | `json` |  |

### `/contracts/{contract}/proofs/{proofId}/content`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getContent` |  |  | `json` | android |

### `/contracts/{contract}/rewards`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `vnd.rewards.v5+json` | `vnd.rewards.v5+json` |  |
| `GET` | `get` | `page` (int), `limit` (int), `readStatus`, `direction` | `vnd.rewards.v5+json` | `vnd.rewards.v5+json` |  |

### `/contracts/{contract}/rewards/configurations`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` | `enable` (boolean), `type` | `vnd.rewards.v4+json` | `vnd.rewards.v4+json` | Biclou, android, site |
| `GET` | `get` | `enable` (boolean), `type` | `vnd.rewards.v5+json` | `vnd.rewards.v5+json` | Biclou, android, site |
| `POST` | `create` |  | `vnd.rewards.v4+json` | `vnd.rewards.v4+json` |  |
| `POST` | `create` |  | `vnd.rewards.v5+json` | `vnd.rewards.v5+json` |  |

### `/contracts/{contract}/rewards/configurations/{configurationName}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `vnd.rewards.v4+json` |  |
| `GET` | `get` |  |  | `vnd.rewards.v5+json` |  |
| `PATCH` | `update` |  | `vnd.rewards.v4+json` | `vnd.rewards.v4+json` |  |
| `PATCH` | `update` |  | `vnd.rewards.v5+json` | `vnd.rewards.v5+json` |  |

### `/contracts/{contract}/rewards/journals`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `searchHistory` | `page` (int), `limit` (int), `updatedAfter` |  | `vnd.rewards.v5+json` |  |

### `/contracts/{contract}/rewards/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `searchAccountRewards` | `page` (int), `limit` (int), `updatedAfter` |  | `vnd.rewards.v5+json` |  |

### `/contracts/{contract}/sales`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |
| `GET` | `findAll` | `id`, `ids`, `accountEmail`, `infoType`, `infoId`, `externalRef`, `subscriptionId`, `subscriptionTypes`, `status`, `natures`, `direction`, `accountTypes`, `saleDateAfter`, `saleDateBefore`, `createdAfter`, `createdBefore`, `updatedAfter`, `updatedBefore`, `isCautionCheckedDate` (boolean), `orderByProperty`, `orderByDirection`, `minimalAmount` (int), `maximalAmount` (int), `limit` (int), `page` (int), `hasDefects` (boolean), `tripMinimalDuration` (int), `tripMaximalDuration` (int) | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |
| `GET` | `findAll` | `id`, `ids`, `accountEmail`, `infoType`, `infoId`, `externalRef`, `subscriptionId`, `subscriptionTypes`, `status`, `natures`, `direction`, `accountTypes`, `saleDateAfter`, `saleDateBefore`, `createdAfter`, `createdBefore`, `updatedAfter`, `updatedBefore`, `isCautionCheckedDate` (boolean), `orderByProperty`, `orderByDirection`, `minimalAmount` (int), `maximalAmount` (int), `limit` (int), `page` (int), `hasDefects` (boolean), `tripMinimalDuration` (int), `tripMaximalDuration` (int) | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |

### `/contracts/{contract}/sales/enterprises/exports`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getEnterprisesSalesExportHistory` |  |  | `vnd.sale.v1+json` |  |

### `/contracts/{contract}/sales/enterprises/exports/{exportId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `updateExportEnterpriseAccountsSalesStatus` |  | `vnd.sale.v1+json` |  |  |

### `/contracts/{contract}/sales/enterprises/{enterpriseId}/exports`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `createEnterpriseSalesExportHistory` |  | `vnd.sale.v1+json` |  |  |

### `/contracts/{contract}/sales/export`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `exportSalesByContractNameAndCriteria` |  | `vnd.sale.v1+json` | `vnd.sale.v1+zip` |  |

### `/contracts/{contract}/sales/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `search` | `id`, `ids`, `accountEmail`, `infoType`, `infoId`, `externalRef`, `subscriptionId`, `subscriptionTypes`, `status`, `natures`, `direction`, `accountTypes`, `saleDateAfter`, `saleDateBefore`, `createdAfter`, `createdBefore`, `updatedAfter`, `updatedBefore`, `isCautionCheckedDate` (boolean), `orderByProperty`, `orderByDirection`, `minimalAmount` (int), `maximalAmount` (int), `limit` (int), `page` (int), `hasDefects` (boolean), `tripMinimalDuration` (int), `tripMaximalDuration` (int) | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |
| `GET` | `search` | `id`, `ids`, `accountEmail`, `infoType`, `infoId`, `externalRef`, `subscriptionId`, `subscriptionTypes`, `status`, `natures`, `direction`, `accountTypes`, `saleDateAfter`, `saleDateBefore`, `createdAfter`, `createdBefore`, `updatedAfter`, `updatedBefore`, `isCautionCheckedDate` (boolean), `orderByProperty`, `orderByDirection`, `minimalAmount` (int), `maximalAmount` (int), `limit` (int), `page` (int), `hasDefects` (boolean), `tripMinimalDuration` (int), `tripMaximalDuration` (int) | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |
| `POST` | `search` | `id`, `ids`, `accountEmail`, `infoType`, `infoId`, `externalRef`, `subscriptionId`, `subscriptionTypes`, `status`, `natures`, `direction`, `accountTypes`, `saleDateAfter`, `saleDateBefore`, `createdAfter`, `createdBefore`, `updatedAfter`, `updatedBefore`, `isCautionCheckedDate` (boolean), `orderByProperty`, `orderByDirection`, `minimalAmount` (int), `maximalAmount` (int), `limit` (int), `page` (int), `hasDefects` (boolean), `tripMinimalDuration` (int), `tripMaximalDuration` (int) | `vnd.sale.v1+json` | `vnd.sale.v1+json` |  |

### `/contracts/{contract}/shops`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findAll` |  |  | `json`, `shop+json`, `vnd.shop.v1+json` | android, site |
| `POST` | `create` |  | `*/*`, `shop+json`, `vnd.shop.v1+json` | `json`, `shop+json`, `vnd.shop.v1+json` |  |

### `/contracts/{contract}/shops/{shopId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `json`, `shop+json`, `vnd.shop.v1+json` |  |
| `PUT` | `update` |  | `*/*`, `shop+json`, `vnd.shop.v1+json` | `json`, `shop+json`, `vnd.shop.v1+json` |  |

### `/contracts/{contract}/sponsoring`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `find` | `contractCode`, `platform`, `type`, `active` (boolean) | `json` | `json` | android, site |
| `POST` | `create` |  | `json` | `json` |  |

### `/contracts/{contract}/sponsoring/{sponsoringId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PATCH` | `patch` |  | `json` | `json` |  |

### `/contracts/{contract}/stationbookmarks/{n}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `json` |  |
| `GET` | `get` |  |  | `vnd.stationbookmarks.v2+json` |  |

### `/contracts/{contract}/stations`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByCriteria` | `number`, `numberLike` (int), `open` (boolean), `active` (boolean), `connected` (boolean), `bonus` (boolean), `maxCapacity` (int), `minCapacity` (int), `metricsEnabled` (boolean) |  | `json`, `station+json`, `vnd.station.v4+json` | Biclou, android, site |
| `POST` | `create` |  | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/arrival`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getArrival` | `latitude` (double), `longitude` (double) | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/checks/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `searchByContractNameAndCriteria` |  | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/departure`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getDeparture` | `latitude` (double), `longitude` (double) | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/location`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByLocation` | `latitude` (double), `longitude` (double) | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/metrics`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PATCH` | `updateMetricsState` |  | `json`, `station+json`, `vnd.station.v4+json` |  |  |

### `/contracts/{contract}/stations/transactionStates`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getTransactionsStateByIds` | `stationNumber` (int), `transactionIds` |  | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  | `json`, `station+json`, `vnd.station.v4+json` |  |
| `GET` | `findById` |  |  | `json`, `station+json`, `vnd.station.v4+json` | Biclou, android, site |
| `GET` | `findByNumber` |  |  | `json`, `station+json`, `vnd.station.v4+json` | Biclou, android, site |
| `HEAD` | `head` |  |  |  |  |
| `PATCH` | `patch` |  | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |
| `PUT` | `update` |  | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{n}/bikes`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findByContractNameAndStationNumber` |  |  | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}/check`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `addStationCheck` |  | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}/lastChecksByDefectSkill`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findLatestChecksByContractNameAndStationAggregatedByDefectSkill` |  |  | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}/pallet`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `managePallet` | `agentId` | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}/resetBikeControl`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `resetBikeControl` | `agentId` |  | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}/schedule`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `stationSchedule` |  | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/stations/{stationNumber}/startBikeControl`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `startBikeControl` | `agentId` | `json`, `station+json`, `vnd.station.v4+json` | `json`, `station+json`, `vnd.station.v4+json` |  |

### `/contracts/{contract}/subscriptions`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |
| `GET` | `get` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v4+json` | `vnd.subscription.v4+json` |  |
| `GET` | `get` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v5+json` | `vnd.subscription.v5+json` |  |
| `GET` | `get` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/subscriptions/ids`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `findAllIds` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v4+json` | `vnd.subscription.v4+json` |  |
| `GET` | `findAllIds` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v5+json` | `vnd.subscription.v5+json` |  |
| `GET` | `findAllIds` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/subscriptions/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `search` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/subscriptions/search/accountIds`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `searchAccountIds` |  | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/subscriptions/{subscriptionId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getOne` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v4+json` | `vnd.subscription.v4+json` |  |
| `GET` | `getOne` | `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v5+json` | `vnd.subscription.v5+json` |  |
| `GET` | `getOne` | `updateStatus` (boolean), `externalRef`, `externalSrc`, `displayRef`, `type`, `typeList`, `updatedAfter`, `subscriptionIds`, `offerCode`, `badgeNumber`, `badgeFormat`, `periods`, `validityEndMin`, `validityEndMax`, `autoRenewal` (boolean), `anniversary`, `noStatus`, `status`, `detailed` (boolean), `accountType`, `accountId`, `accountLocked` (boolean), `isLocked` (boolean), `paymentProvider`, `page` (int), `limit` (int), `periodLimit` (int), `forceUnlimited` (boolean), `sort`, `countTotal` (boolean) | `vnd.subscription.v6+json` | `vnd.subscription.v6+json` |  |
| `HEAD` | `head` |  |  |  |  |

### `/contracts/{contract}/subscriptions/{subscriptionId}/account`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getAccountId` |  |  | `vnd.subscription.v6+json` |  |

### `/contracts/{contract}/subscriptions/{subscriptionId}/email`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getEmail` |  |  | `vnd.subscription.v4+json` |  |
| `GET` | `getEmail` |  |  | `vnd.subscription.v5+json` |  |

### `/contracts/{contract}/tempAccesses/{phoneNumber}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  |  |  |  |
| `GET` | `getOne` |  |  | `json` |  |

### `/contracts/{contract}/topics`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `get` |  |  | `json`, `topic+json`, `vnd.topic.v1+json` |  |
| `GET` | `get` |  |  | `vnd.topic.v2+json` |  |

### `/contracts/{contract}/topics/{topicId}`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `PUT` | `updateRanks` |  | `json`, `topic+json`, `vnd.topic.v1+json` | `json`, `topic+json`, `vnd.topic.v1+json` |  |
| `PUT` | `updateRanks` |  | `vnd.topic.v2+json` | `vnd.topic.v2+json` |  |

### `/contracts/{contract}/transactions`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `DELETE` | `delete` |  | `vnd.transaction.v1+json` | `vnd.transaction.v1+json` |  |
| `GET` | `get` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int) | `vnd.invoices.v2+json` | `vnd.invoices.v2+json` |  |
| `GET` | `get` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int) | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |
| `GET` | `get` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int), `showRegulationId` (boolean) | `vnd.transaction.v1+json` | `vnd.transaction.v1+json` |  |
| `POST` | `create` | `limit` (int) | `vnd.invoices.v2+json` | `vnd.invoices.v2+json` |  |
| `POST` | `create` | `limit` (int) | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |
| `POST` | `create` | `limit` (int) | `vnd.transaction.v1+json` | `vnd.transaction.v1+json` |  |

### `/contracts/{contract}/transactions/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `search` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int) | `vnd.invoices.v2+json` | `vnd.invoices.v2+json` |  |
| `GET` | `search` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int) | `vnd.invoices.v4+json` | `vnd.invoices.v4+json` |  |
| `GET` | `search` | `id`, `accountEmail`, `amount` (int), `pankey`, `paymentProvider`, `limit` (int), `sort`, `status`, `nature`, `parent`, `createdBefore`, `createdAfter`, `updatedBefore`, `updatedAfter`, `minimalAmount` (int), `maximalAmount` (int), `submittedBefore`, `submittedAfter`, `submissionNumberMin` (int), `submissionNumberMax` (int), `showRegulationId` (boolean) | `vnd.transaction.v1+json` | `vnd.transaction.v1+json` |  |

### `/contracts/{contract}/trips`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `releaseBikeByCard` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/forceRelease`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `forceReleaseBike` | `agentId` | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/last`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `GET` | `getLastTripPerAccount` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/releaseBikes`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `releaseBikes` | `agentId` | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/routes/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `getAnonymizedTripsRoutes` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/search`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `search` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/search-cases`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `searchSalesForceCases` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/search/accountIds`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `searchAccountIds` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/{tripId}/close`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `close` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

### `/contracts/{contract}/trips/{tripId}/send-mail`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `sendMail` |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |  |

### `/contracts/{contract}/trips/{tripId}/sync-kiwi`

| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |
| --- | --- | --- | --- | --- | --- |
| `POST` | `syncKiwi` |  |  | `vnd.trip.v5+json`, `vnd.trip.v6+json` |  |

## Routes des clients que le serveur ne sert pas

Routes de Biclou, de l'app Android ou du site auxquelles `OPTIONS` reçoit une page 404 de routage (Tomcat ou nginx), avec un identifiant texte comme avec un nombre.

| Chemin | Cité par |
| --- | --- |
| `/contracts/{contract}/accounts/{accountId}/payment/mandate` | cyclocity-api-doc, docs/api.md, site |
| `/contracts/{contract}/migrations` | cyclocity-api-doc, docs/api.md, site |
| `/contracts/{contract}/migrations/{kiwiId}` | docs/api.md, site |
| `/contracts/{contract}/migrations/{kiwiId}/login` | cyclocity-api-doc, docs/api.md, site |
| `/contracts/{contract}/parks` | cyclocity-api-doc, docs/api.md, site |
| `/contracts/{contract}/stations/{id}/info` | cyclocity-api-doc, docs/api.md, site |

## Chemins qui répondent sans description

Réponse à `OPTIONS` autre qu'une description WADL : un autre serveur derrière le même frontal, ou un service qui répond avec un code d'erreur.

| Chemin | Statut | Code | Allow | Type |
| --- | --- | --- | --- | --- |
| `/identities` | 302 |  |  |  |
| `/identities/contracts` | 200 |  |  |  |
| `/identities/contracts/{c}` | 200 |  |  |  |
| `/identities/contracts/{c}/anonymous` | 200 |  |  |  |
| `/identities/contracts/{c}/users` | 200 |  |  |  |
| `/identities/contracts/{c}/users/login` | 200 |  |  |  |
| `/identities/contracts/{c}/users/{email}` | 200 |  |  |  |
| `/identities/contracts/{c}/users/{email}/reset` | 200 |  |  |  |
| `/identities/contracts/{c}/users/{email}/verify` | 200 |  |  |  |
| `/identities/contracts/{c}/verify` | 200 |  |  |  |
| `/identities/contracts/{c}/verify/{email}` | 200 |  |  |  |
| `/identities/contracts/{c}/verify/{email}/registration` | 200 |  |  |  |
| `/identities/token` | 200 |  |  |  |
| `/identities/users` | 200 |  |  |  |
| `/identities/users/login` | 200 |  |  |  |
| `/identities/users/{email}` | 200 |  |  |  |
| `/identities/users/{email}/reset` | 200 |  |  |  |
| `/open-data-platform-webapp/vls/v3/stations` | 200 |  |  | text/plain; charset=UTF-8 |
