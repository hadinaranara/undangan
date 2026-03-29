import { util } from './util.js';
import { storage } from './storage.js';
import { dto } from '../connection/dto.js';
import { request, HTTP_POST, HTTP_GET, HTTP_STATUS_OK } from '../connection/request.js';

export const session = (() => {

    /**
     * @returns {boolean}
     */
    const isSupabaseDirectMode = () => {
        const rawUrl = (document.body.getAttribute('data-url') ?? '').trim();
        if (rawUrl.length === 0) {
            return false;
        }

        try {
            const url = new URL(rawUrl);
            return /\.supabase\.co$/i.test(url.host) && !url.pathname.startsWith('/functions/v1');
        } catch {
            return false;
        }
    };

    /**
     * @type {ReturnType<typeof storage>|null}
     */
    let ses = null;

    /**
     * @returns {string|null}
     */
    const getToken = () => ses.get('token');

    /**
     * @param {string} token
     * @returns {void}
     */
    const setToken = (token) => ses.set('token', token);

    /**
     * @param {object} body
     * @returns {Promise<boolean>}
     */
    const login = (body) => {
        return request(HTTP_POST, '/api/session')
            .body(body)
            .send(dto.tokenResponse)
            .then((res) => {
                if (res.code === HTTP_STATUS_OK) {
                    setToken(res.data.token);
                }

                return res.code === HTTP_STATUS_OK;
            });
    };

    /**
     * @returns {void}
     */
    const logout = () => ses.unset('token');

    /**
     * @returns {boolean}
     */
    const isAdmin = () => String(getToken() ?? '.').split('.').length === 3;

    /**
     * @param {string} token
     * @returns {Promise<object>}
     */
    const guest = (token) => {
        if (isSupabaseDirectMode()) {
            const config = storage('config');
            const confetti = document.body.getAttribute('data-confetti') === 'true';

            config.set('is_confetti_animation', confetti);
            config.set('can_reply', false);
            config.set('can_edit', false);
            config.set('can_delete', false);
            config.set('can_like', false);
            config.set('tz', 'Asia/Jakarta');

            setToken(token);

            return Promise.resolve({
                code: HTTP_STATUS_OK,
                data: {
                    is_confetti_animation: confetti,
                    can_reply: false,
                    can_edit: false,
                    can_delete: false,
                    can_like: false,
                    tz: 'Asia/Jakarta',
                },
                error: null,
            });
        }

        return request(HTTP_GET, '/api/v2/config')
            .withCache(1000 * 60 * 30)
            .withForceCache()
            .token(token)
            .send()
            .then((res) => {
                if (res.code !== HTTP_STATUS_OK) {
                    throw new Error('failed to get config.');
                }

                const config = storage('config');
                for (const [k, v] of Object.entries(res.data)) {
                    config.set(k, v);
                }

                setToken(token);
                return res;
            });
    };

    /**
     * @returns {object|null}
     */
    const decode = () => {
        if (!isAdmin()) {
            return null;
        }

        try {
            return JSON.parse(util.base64Decode(getToken().split('.')[1]));
        } catch {
            return null;
        }
    };

    /**
     * @returns {boolean}
     */
    const isValid = () => {
        if (!isAdmin()) {
            return false;
        }

        return (decode()?.exp ?? 0) > (Date.now() / 1000);
    };

    /**
     * @returns {void}
     */
    const init = () => {
        ses = storage('session');
    };

    return {
        init,
        guest,
        isValid,
        login,
        logout,
        decode,
        isAdmin,
        setToken,
        getToken,
    };
})();