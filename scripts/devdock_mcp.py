"""DevDock's per-user login worker. Never starts the Git manager."""
import logging
from logging.handlers import RotatingFileHandler
import os
from pathlib import Path

from checkpoint_manager.blender_bridge import BlenderBridge
from checkpoint_manager.desktop import SingleInstance
from checkpoint_manager.mcp_auto import AutoConnect, watch


def main():
    state = Path(os.environ['LOCALAPPDATA']) / 'GAFGitCheckpointManager'
    auto = AutoConnect(state)
    if not auto.enabled:
        return
    try:
        lock = SingleInstance(state / 'mcp-auto.lock')
    except RuntimeError:
        return
    try:
        handler = RotatingFileHandler(state / 'mcp-auto.log', maxBytes=65536, backupCount=1, encoding='utf-8')
        handler.setFormatter(logging.Formatter('%(asctime)s  %(message)s'))
        logger = logging.getLogger('devdock.mcp')
        logger.setLevel(logging.INFO)
        logger.addHandler(handler)
        logger.info('DevDock MCP · PID %d', os.getpid())
        try:
            watch(auto, BlenderBridge(state), logger)
        except Exception:
            logger.exception('Lỗi theo dõi Blender MCP')
            raise
        finally:
            logger.removeHandler(handler)
            handler.close()
    finally:
        lock.close()


if __name__ == '__main__':
    main()
