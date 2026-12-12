"""Errors raised by the services. main.py turns them into HTTP responses.

The services don't raise HTTPException themselves, so the AI's tool calling
(services/ai.py, R4) can call them and catch these errors as plain Python.
The messages are shown to the user, so they are in Romanian and non-technical.
"""


class NotFoundError(Exception):
    """-> 404"""


class InvalidInputError(Exception):
    """-> 400"""
